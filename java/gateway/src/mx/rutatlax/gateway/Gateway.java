package mx.rutatlax.gateway;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.Executors;
import mx.rutatlax.comun.Config;
import mx.rutatlax.comun.Json;
import mx.rutatlax.comun.Jwt;
import mx.rutatlax.comun.Web;
import mx.rutatlax.comun.Web.ErrorHttp;

public class Gateway {

    record Servicio(String nombre, String lenguaje, int puerto) {}

    static final Map<String, Servicio> SERVICIOS = new LinkedHashMap<>();
    static final HttpClient CLIENTE = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).connectTimeout(Duration.ofSeconds(2)).build();
    static Path web;

    public static void main(String[] args) throws Exception {
        SERVICIOS.put("auth", new Servicio("auth-service", "Java", Config.entero("PUERTO_AUTH", 8081)));
        SERVICIOS.put("ventas", new Servicio("ventas-service", "Java", Config.entero("PUERTO_VENTAS", 8082)));
        SERVICIOS.put("catalogo", new Servicio("catalogo-service", "Python", Config.entero("PUERTO_CATALOGO", 8001)));
        SERVICIOS.put("pagos", new Servicio("pagos-service", "Python", Config.entero("PUERTO_PAGOS", 8002)));
        SERVICIOS.put("reportes", new Servicio("reportes-service", "Python", Config.entero("PUERTO_REPORTES", 8003)));

        web = Path.of(Config.get("WEB_DIR", "web")).toAbsolutePath().normalize();
        int puerto = Config.entero("PUERTO_GATEWAY", 8080);
        HttpServer srv = HttpServer.create(new InetSocketAddress(puerto), 0);
        srv.setExecutor(Executors.newVirtualThreadPerTaskExecutor());
        srv.createContext("/api/", Gateway::api);
        srv.createContext("/", Gateway::estatico);
        srv.start();
        log("API Gateway listo en http://localhost:" + puerto + "  (web: " + web + ")");
    }

    static Set<String> rolesPermitidos(String servicio, String metodo, String resto) {
        Set<String> todos = Set.of("admin", "gerente", "taquilla", "logistica");
        boolean lectura = metodo.equals("GET");
        return switch (servicio) {
            case "auth" -> resto.equals("/login") ? Set.of() : todos;
            case "catalogo" -> lectura ? todos : Set.of("logistica", "admin");
            case "ventas" -> Set.of("taquilla", "admin");
            case "pagos" -> lectura ? Set.of("taquilla", "gerente", "admin") : Set.of("taquilla", "admin");
            case "reportes" -> Set.of("gerente", "admin");
            default -> null;
        };
    }

    static void api(HttpExchange ex) {
        long t0 = System.nanoTime();
        String ruta = ex.getRequestURI().getPath();
        String metodo = ex.getRequestMethod();
        String usuario = "-";
        int estado;
        try {
            if (ruta.equals("/api/estado")) {
                responder(ex, 200, Json.escribir(estado()).getBytes(), "application/json; charset=utf-8");
                return;
            }
            String sin = ruta.substring("/api/".length());
            int k = sin.indexOf('/');
            String servicio = k < 0 ? sin : sin.substring(0, k);
            String resto = k < 0 ? "/" : sin.substring(k);
            Servicio s = SERVICIOS.get(servicio);
            Set<String> roles = rolesPermitidos(servicio, metodo, resto);
            if (s == null || roles == null) throw new ErrorHttp(404, "No existe el microservicio '" + servicio + "'");

            String auth = ex.getRequestHeaders().getFirst("Authorization");
            if (!roles.isEmpty()) {
                Map<String, Object> claims = Jwt.verificar(Jwt.deCabecera(auth), Config.jwtSecreto());
                usuario = claims.get("sub") + "/" + claims.get("rol");
                if (!roles.contains(String.valueOf(claims.get("rol")))) {
                    throw new ErrorHttp(403, "El gateway bloqueo la peticion: el rol " + claims.get("rol")
                            + " no puede usar " + metodo + " en " + s.nombre());
                }
            }

            String query = ex.getRequestURI().getRawQuery();
            URI destino = URI.create("http://127.0.0.1:" + s.puerto() + resto + (query == null ? "" : "?" + query));
            byte[] cuerpo = ex.getRequestBody().readAllBytes();
            HttpRequest.Builder rb = HttpRequest.newBuilder(destino)
                    .timeout(Duration.ofSeconds(20))
                    .method(metodo, cuerpo.length == 0 ? HttpRequest.BodyPublishers.noBody()
                            : HttpRequest.BodyPublishers.ofByteArray(cuerpo))
                    .header("X-Gateway", "rutatlax");
            if (auth != null) rb.header("Authorization", auth);
            String tipo = ex.getRequestHeaders().getFirst("Content-Type");
            if (tipo != null) rb.header("Content-Type", tipo);

            HttpResponse<byte[]> r;
            try {
                r = CLIENTE.send(rb.build(), HttpResponse.BodyHandlers.ofByteArray());
            } catch (IOException e) {
                throw new ErrorHttp(503, "El microservicio " + s.nombre() + " (" + s.lenguaje()
                        + ", puerto " + s.puerto() + ") no esta disponible");
            }
            estado = r.statusCode();
            responder(ex, estado, r.body(), r.headers().firstValue("Content-Type").orElse("application/json"));
            log(String.format("%s %s -> %s:%d %d (%d ms) %s", metodo, ruta, s.nombre(), s.puerto(), estado,
                    (System.nanoTime() - t0) / 1_000_000, usuario));
        } catch (ErrorHttp e) {
            try {
                responder(ex, e.estado, Json.escribir(Web.error(e.getMessage())).getBytes(java.nio.charset.StandardCharsets.UTF_8),
                        "application/json; charset=utf-8");
            } catch (IOException ignorada) {
            }
            log(String.format("%s %s -> %d BLOQUEADO: %s %s", metodo, ruta, e.estado, e.getMessage(), usuario));
        } catch (Exception e) {
            try {
                responder(ex, 500, Json.escribir(Web.error("Error en gateway: " + e.getMessage())).getBytes(),
                        "application/json; charset=utf-8");
            } catch (IOException ignorada) {
            }
            e.printStackTrace();
        }
    }

    static List<Map<String, Object>> estado() {
        List<CompletableFuture<Map<String, Object>>> tareas = new ArrayList<>();
        for (Map.Entry<String, Servicio> e : SERVICIOS.entrySet()) {
            Servicio s = e.getValue();
            HttpRequest req = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + s.puerto() + "/salud"))
                    .timeout(Duration.ofMillis(1500)).build();
            tareas.add(CLIENTE.sendAsync(req, HttpResponse.BodyHandlers.ofString())
                    .handle((r, err) -> {
                        Map<String, Object> m = new LinkedHashMap<>();
                        m.put("clave", e.getKey());
                        m.put("servicio", s.nombre());
                        m.put("puerto", s.puerto());
                        m.put("lenguaje", s.lenguaje());
                        boolean ok = err == null && r.statusCode() == 200;
                        m.put("activo", ok);
                        if (ok) {
                            Object l = Json.objeto(r.body()).get("lenguaje");
                            if (l != null) m.put("lenguaje", l);
                        }
                        return m;
                    }));
        }
        List<Map<String, Object>> lista = new ArrayList<>();
        Map<String, Object> gw = new LinkedHashMap<>();
        gw.put("clave", "gateway");
        gw.put("servicio", "api-gateway");
        gw.put("puerto", Config.entero("PUERTO_GATEWAY", 8080));
        gw.put("lenguaje", "Java " + Runtime.version().feature());
        gw.put("activo", true);
        lista.add(gw);
        for (var t : tareas) lista.add(t.join());
        return lista;
    }

    static void estatico(HttpExchange ex) throws IOException {
        String ruta = ex.getRequestURI().getPath();
        if (ruta.equals("/")) ruta = "/index.html";
        Path f = web.resolve(ruta.substring(1)).normalize();
        if (!f.startsWith(web) || !Files.isRegularFile(f)) {
            responder(ex, 404, "No encontrado".getBytes(), "text/plain; charset=utf-8");
            return;
        }
        String n = f.getFileName().toString();
        String tipo = n.endsWith(".html") ? "text/html; charset=utf-8"
                : n.endsWith(".css") ? "text/css; charset=utf-8"
                : n.endsWith(".js") ? "application/javascript; charset=utf-8"
                : n.endsWith(".svg") ? "image/svg+xml"
                : n.endsWith(".png") ? "image/png" : "application/octet-stream";
        ex.getResponseHeaders().set("Cache-Control", "no-cache");
        responder(ex, 200, Files.readAllBytes(f), tipo);
    }

    static void responder(HttpExchange ex, int estado, byte[] datos, String tipo) throws IOException {
        ex.getResponseHeaders().set("Content-Type", tipo);
        ex.sendResponseHeaders(estado, datos.length == 0 ? -1 : datos.length);
        if (datos.length > 0) {
            try (OutputStream os = ex.getResponseBody()) {
                os.write(datos);
            }
        } else {
            ex.close();
        }
    }

    static void log(String msg) {
        System.out.println("[" + LocalTime.now().format(DateTimeFormatter.ofPattern("HH:mm:ss")) + "] [api-gateway] " + msg);
    }
}
