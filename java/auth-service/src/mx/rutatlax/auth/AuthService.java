package mx.rutatlax.auth;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;
import mx.rutatlax.comun.Config;
import mx.rutatlax.comun.Jwt;
import mx.rutatlax.comun.Web;
import mx.rutatlax.comun.Web.ErrorHttp;

public class AuthService {

    static final Set<String> TODOS = Set.of("admin", "gerente", "taquilla", "logistica");
    static final long DURACION_SESION = 8 * 3600;

    public static void main(String[] args) throws Exception {
        Web.Servidor s = new Web.Servidor("auth-service", Config.entero("PUERTO_AUTH", 8081));
        s.post("/login", Set.of(), AuthService::login);
        s.get("/me", TODOS, p -> p.usuario);
        s.iniciar();
    }

    static Object login(Web.Peticion p) throws Exception {
        Map<String, Object> b = p.json();
        String usuario = Web.texto(b, "usuario", true);
        String contrasena = Web.texto(b, "contrasena", true);
        if (!usuario.matches("[A-Za-z0-9_]{3,32}")) throw new ErrorHttp(400, "Usuario no valido");

        String rolBd;
        try (Connection c = DriverManager.getConnection(Config.urlBd(true), usuario, contrasena);
             Statement st = c.createStatement();
             ResultSet rs = st.executeQuery("SELECT CURRENT_ROLE()")) {
            rs.next();
            rolBd = rs.getString(1);
        } catch (SQLException e) {
            int codigo = e.getErrorCode();
            if (codigo == 1045) throw new ErrorHttp(401, "Usuario o contrasena incorrectos");
            if (codigo == 3118 || codigo == 3955 || codigo == 3957) {
                throw new ErrorHttp(423, "Cuenta bloqueada por intentos fallidos. Espera un dia o pide al admin que la desbloquee");
            }
            if (codigo == 1044) throw new ErrorHttp(403, "Ese usuario no tiene acceso a la base boletos_autobus");
            throw new ErrorHttp(503, "No se pudo conectar a MySQL: " + Web.mensajeSql(e));
        }

        String rol = rolDesdeBd(rolBd);
        if (rol == null) throw new ErrorHttp(403, "El usuario no tiene ninguno de los roles del sistema");

        Map<String, Object> claims = new LinkedHashMap<>();
        claims.put("sub", usuario);
        claims.put("rol", rol);
        claims.put("rol_bd", "rol_" + rol);
        String token = Jwt.crear(claims, Config.jwtSecreto(), DURACION_SESION);

        Map<String, Object> r = new LinkedHashMap<>();
        r.put("token", token);
        r.put("usuario", usuario);
        r.put("rol", rol);
        r.put("expira_en_segundos", DURACION_SESION);
        return r;
    }

    static String rolDesdeBd(String rolBd) {
        if (rolBd == null) return null;
        for (String r : new String[] {"admin", "gerente", "taquilla", "logistica"}) {
            if (rolBd.contains("`rol_" + r + "`")) return r;
        }
        return null;
    }
}
