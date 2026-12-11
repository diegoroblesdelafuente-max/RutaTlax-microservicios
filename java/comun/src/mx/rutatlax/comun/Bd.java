package mx.rutatlax.comun;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Time;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public final class Bd {

    private final String usuario;
    private final String contrasena;

    public Bd(String usuario, String contrasena) {
        this.usuario = usuario;
        this.contrasena = contrasena;
    }

    public Connection conectar() throws SQLException {
        return DriverManager.getConnection(Config.urlBd(true), usuario, contrasena);
    }

    public String usuario() {
        return usuario;
    }

    public List<Map<String, Object>> consultar(String sql, Object... params) throws SQLException {
        try (Connection c = conectar()) {
            return consultar(c, sql, params);
        }
    }

    public static List<Map<String, Object>> consultar(Connection c, String sql, Object... params) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement(sql)) {
            for (int i = 0; i < params.length; i++) ps.setObject(i + 1, params[i]);
            try (ResultSet rs = ps.executeQuery()) {
                return filas(rs);
            }
        }
    }

    public static List<Map<String, Object>> filas(ResultSet rs) throws SQLException {
        List<Map<String, Object>> lista = new ArrayList<>();
        ResultSetMetaData md = rs.getMetaData();
        while (rs.next()) {
            Map<String, Object> fila = new LinkedHashMap<>();
            for (int i = 1; i <= md.getColumnCount(); i++) {
                Object v = rs.getObject(i);
                if (v instanceof Timestamp ts) v = ts.toLocalDateTime().toString().replace('T', ' ');
                else if (v instanceof java.sql.Date d) v = d.toString();
                else if (v instanceof Time t) v = t.toString();
                else if (v instanceof java.time.LocalDateTime ldt) v = ldt.toString().replace('T', ' ');
                fila.put(md.getColumnLabel(i), v);
            }
            lista.add(fila);
        }
        return lista;
    }
}
