package mx.rutatlax.comun;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashMap;
import java.util.Map;

public final class Config {

    private static final Map<String, String> VALORES = new HashMap<>();

    static {
        Path dir = Path.of("").toAbsolutePath();
        for (int i = 0; i < 4 && dir != null; i++, dir = dir.getParent()) {
            Path f = dir.resolve("config.env");
            if (Files.isRegularFile(f)) {
                try {
                    for (String linea : Files.readAllLines(f, StandardCharsets.UTF_8)) {
                        linea = linea.trim();
                        if (linea.isEmpty() || linea.startsWith("#") || !linea.contains("=")) continue;
                        int k = linea.indexOf('=');
                        VALORES.put(linea.substring(0, k).trim(), linea.substring(k + 1).trim());
                    }
                } catch (IOException e) {
                    System.err.println("No se pudo leer " + f + ": " + e.getMessage());
                }
                break;
            }
        }
    }

    private Config() {}

    public static String get(String clave, String porDefecto) {
        String env = System.getenv(clave);
        if (env != null && !env.isBlank()) return env;
        return VALORES.getOrDefault(clave, porDefecto);
    }

    public static int entero(String clave, int porDefecto) {
        return Integer.parseInt(get(clave, String.valueOf(porDefecto)));
    }

    public static String jwtSecreto() {
        return get("JWT_SECRETO", "nadie-se-sabe-esta-llave-ni-yo-xd-2026");
    }

    public static String urlBd(boolean conBase) {
        String host = get("BD_HOST", "127.0.0.1");
        String puerto = get("BD_PUERTO", "3306");
        String base = conBase ? get("BD_NOMBRE", "boletos_autobus") : "";
        return "jdbc:mariadb://" + host + ":" + puerto + "/" + base
                + "?allowPublicKeyRetrieval=true&useSsl=false&connectTimeout=5000";
    }
}
