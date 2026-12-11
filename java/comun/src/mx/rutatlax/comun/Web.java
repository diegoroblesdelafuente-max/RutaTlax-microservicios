package mx.rutatlax.comun;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.Executors;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public final class Web {

    private Web() {}

    public static class ErrorHttp extends RuntimeException {
        public final int estado;

        public ErrorHttp(int estado, String mensaje) {
            super(mensaje);
            this.estado = estado;
        }
    }

    @FunctionalInterface
    public interface Manejador {
        Object manejar(Peticion p) throws Exception;
    }

    public static final class Peticion {
        public final HttpExchange ex;
        public final Map<String, String> ruta = new HashMap<>();
        public final Map<String, String> query = new HashMap<>();
        public Map<String, Object> usuario;
        private Map<String, Object> cuerpo;

        Peticion(HttpExchange ex) {
            this.ex = ex;
            String q = ex.getRequestURI().getRawQuery();
            if (q != null) {
                for (String par : q.split("&")) {
                    if (par.isEmpty()) continue;
                    int k = par.indexOf('=');
                    String c = k < 0 ? par : par.substring(0, k);
                    String v = k < 0 ? "" : par.substring(k + 1);
                    query.put(URLDecoder.decode(c, StandardCharsets.UTF_8), URLDecoder.decode(v, StandardCharsets.UTF_8));
                }
            }
        }

        public Map<String, Object> json() throws IOException {
            if (cuerpo == null) {
                String texto = new String(ex.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
                try {
                    cuerpo = Json.objeto(texto);
                } catch (RuntimeException e) {
                    throw new ErrorHttp(400, "El cuerpo de la peticion no es JSON valido");
                }
            }
            return cuerpo;
        }

        public int rutaInt(String nombre) {
            try {
                return Integer.parseInt(ruta.get(nombre));
            } catch (NumberFormatException e) {
                throw new ErrorHttp(400, "El parametro " + nombre + " debe ser numerico");
            }
        }

        public String usuarioNombre() {
            return usuario == null ? "-" : String.valueOf(usuario.get("sub"));
        }
    }

    private record Ruta(String metodo, Pattern patron, List<String> nombres, Set<String> roles, Manejador manejador) {}

    public static final class Servidor {
        private final String nombre;
        private final int puerto;
        private final List<Ruta> rutas = new ArrayList<>();

        public Servidor(String nombre, int puerto) {
            this.nombre = nombre;
            this.puerto = puerto;
            agregar("GET", "/salud", Set.of(), p -> {
                Map<String, Object> r = new LinkedHashMap<>();
                r.put("servicio", nombre);
                r.put("estado", "OK");
                r.put("lenguaje", "Java " + Runtime.version().feature());
                return r;
            });
        }

        public Servidor get(String ruta, Set<String> roles, Manejador m) { return agregar("GET", ruta, roles, m); }
        public Servidor post(String ruta, Set<String> roles, Manejador m) { return agregar("POST", ruta, roles, m); }

        private Servidor agregar(String metodo, String ruta, Set<String> roles, Manejador m) {
            List<String> nombres = new ArrayList<>();
            Matcher mt = Pattern.compile("\\{(\\w+)\\}").matcher(ruta);
            StringBuilder regex = new StringBuilder();
            int ultimo = 0;
            while (mt.find()) {
                regex.append(Pattern.quote(ruta.substring(ultimo, mt.start()))).append("([^/]+)");
                nombres.add(mt.group(1));
                ultimo = mt.end();
            }
            regex.append(Pattern.quote(ruta.substring(ultimo)));
            rutas.add(new Ruta(metodo, Pattern.compile("^" + regex + "/?$"), nombres, roles, m));
            return this;
        }

        public void iniciar() throws IOException {
            HttpServer srv = HttpServer.create(new InetSocketAddress("127.0.0.1", puerto), 0);
            srv.setExecutor(Executors.newVirtualThreadPerTaskExecutor());
            srv.createContext("/", this::atender);
            srv.start();
            log("listo en http://127.0.0.1:" + puerto);
        }

        private void atender(HttpExchange ex) {
            long t0 = System.nanoTime();
            Peticion p = new Peticion(ex);
            int estado;
            Object resp;
            try {
                Ruta r = buscar(ex.getRequestMethod(), ex.getRequestURI().getPath(), p);
                if (!r.roles().isEmpty()) {
                    p.usuario = Jwt.verificar(Jwt.deCabecera(ex.getRequestHeaders().getFirst("Authorization")), Config.jwtSecreto());
                    if (!r.roles().contains(String.valueOf(p.usuario.get("rol")))) {
                        throw new ErrorHttp(403, "Tu rol (" + p.usuario.get("rol") + ") no tiene permiso para esta operacion");
                    }
                }
                resp = r.manejador().manejar(p);
                estado = 200;
            } catch (ErrorHttp e) {
                estado = e.estado;
                resp = error(e.getMessage());
            } catch (SQLException e) {
                estado = estadoSql(e);
                resp = error(mensajeSql(e));
            } catch (Exception e) {
                estado = 500;
                resp = error("Error interno: " + e.getMessage());
                e.printStackTrace();
            }
            try {
                enviar(ex, estado, resp);
            } catch (IOException ignorada) {
            }
            log(String.format("%s %s -> %d (%d ms) usuario=%s", ex.getRequestMethod(), ex.getRequestURI().getPath(),
                    estado, (System.nanoTime() - t0) / 1_000_000, p.usuarioNombre()));
        }

        private Ruta buscar(String metodo, String ruta, Peticion p) {
            boolean existe = false;
            for (Ruta r : rutas) {
                Matcher m = r.patron().matcher(ruta);
                if (m.matches()) {
                    existe = true;
                    if (r.metodo().equals(metodo)) {
                        for (int i = 0; i < r.nombres().size(); i++) {
                            p.ruta.put(r.nombres().get(i), URLDecoder.decode(m.group(i + 1), StandardCharsets.UTF_8));
                        }
                        return r;
                    }
                }
            }
            throw new ErrorHttp(existe ? 405 : 404, existe ? "Metodo no permitido" : "Ruta no encontrada: " + ruta);
        }

        public void log(String msg) {
            System.out.println("[" + LocalTime.now().format(DateTimeFormatter.ofPattern("HH:mm:ss")) + "] [" + nombre + "] " + msg);
        }
    }

    public static Map<String, Object> error(String mensaje) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("error", mensaje);
        return m;
    }

    public static int estadoSql(SQLException e) {
        String estado = e.getSQLState();
        int codigo = e.getErrorCode();
        if ("45000".equals(estado) || codigo == 3819 || codigo == 1062 || codigo == 1452 || codigo == 1451
                || codigo == 1048 || codigo == 1406 || codigo == 1265 || codigo == 1366 || codigo == 1292) {
            return 409;
        }
        if (codigo == 1142 || codigo == 1143 || codigo == 1370 || codigo == 1044) return 403;
        if (codigo == 1045) return 401;
        return 500;
    }

    public static String mensajeSql(SQLException e) {
        String m = e.getMessage();
        int k = m.lastIndexOf("Query is:");
        if (k > 0) m = m.substring(0, k);
        m = m.replaceFirst("^\\(conn=\\d+\\)\\s*", "").trim();
        int codigo = e.getErrorCode();
        if (codigo == 1142 || codigo == 1143 || codigo == 1370) return "La base de datos nego el permiso: " + m;
        if (codigo == 3819) return "Dato rechazado por una regla de la base: " + m;
        if (codigo == 1062) return "Ese registro ya existe (dato duplicado)";
        return m;
    }

    public static void enviar(HttpExchange ex, int estado, Object cuerpo) throws IOException {
        byte[] datos = Json.escribir(cuerpo).getBytes(StandardCharsets.UTF_8);
        ex.getResponseHeaders().set("Content-Type", "application/json; charset=utf-8");
        ex.sendResponseHeaders(estado, datos.length);
        try (OutputStream os = ex.getResponseBody()) {
            os.write(datos);
        }
    }

    public static String texto(Map<String, Object> m, String clave, boolean obligatorio) {
        Object v = m.get(clave);
        String s = v == null ? null : String.valueOf(v).trim();
        if (obligatorio && (s == null || s.isEmpty())) throw new ErrorHttp(400, "Falta el campo " + clave);
        return s == null || s.isEmpty() ? null : s;
    }

    public static int entero(Map<String, Object> m, String clave) {
        Object v = m.get(clave);
        if (v instanceof Number n) return n.intValue();
        try {
            return Integer.parseInt(String.valueOf(v).trim());
        } catch (Exception e) {
            throw new ErrorHttp(400, "El campo " + clave + " debe ser numerico");
        }
    }
}
