package mx.rutatlax.ventas;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import mx.rutatlax.comun.Bd;
import mx.rutatlax.comun.Config;
import mx.rutatlax.comun.Json;
import mx.rutatlax.comun.Web;
import mx.rutatlax.comun.Web.ErrorHttp;

public class VentasService {

    static final Set<String> VENDEN = Set.of("taquilla", "admin");
    static Bd bd;

    public static void main(String[] args) throws Exception {
        bd = new Bd(Config.get("BD_USUARIO_VENTAS", "taquilla1"), Config.get("BD_PASS_VENTAS", "ChambeaNoLlores#2026"));
        Web.Servidor s = new Web.Servidor("ventas-service", Config.entero("PUERTO_VENTAS", 8082));
        s.get("/clientes", VENDEN, VentasService::buscarClientes);
        s.post("/clientes", VENDEN, VentasService::crearCliente);
        s.get("/tipos", VENDEN, p -> bd.consultar(
                "SELECT id_tipo, nombre, porcentaje_descuento FROM TIPO_PASAJERO ORDER BY id_tipo"));
        s.post("/comprar", VENDEN, VentasService::comprar);
        s.get("/reservas/{folio}", VENDEN, VentasService::verReserva);
        s.post("/reservas/{folio}/cancelar", VENDEN, VentasService::cancelar);
        s.post("/boletos/{id}/asiento", VENDEN, VentasService::cambiarAsiento);
        s.log("conectando a MySQL como " + bd.usuario() + " (rol_taquilla)");
        s.iniciar();
    }

    static Object buscarClientes(Web.Peticion p) throws Exception {
        String q = p.query.getOrDefault("q", "").trim();
        String like = "%" + q + "%";
        return bd.consultar(
                "SELECT id_cliente, nombre, apellidos, correo, telefono FROM CLIENTE "
                        + "WHERE CONCAT(nombre, ' ', apellidos) LIKE ? OR correo LIKE ? OR telefono LIKE ? "
                        + "ORDER BY nombre, apellidos LIMIT 30",
                like, like, like);
    }

    static Object crearCliente(Web.Peticion p) throws Exception {
        Map<String, Object> b = p.json();
        String nombre = Web.texto(b, "nombre", true);
        String apellidos = Web.texto(b, "apellidos", true);
        String correo = Web.texto(b, "correo", false);
        String telefono = Web.texto(b, "telefono", false);
        try (Connection c = bd.conectar();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO CLIENTE (nombre, apellidos, correo, telefono) VALUES (?, ?, ?, ?)",
                     PreparedStatement.RETURN_GENERATED_KEYS)) {
            ps.setString(1, nombre);
            ps.setString(2, apellidos);
            ps.setString(3, correo);
            ps.setString(4, telefono);
            ps.executeUpdate();
            var rs = ps.getGeneratedKeys();
            rs.next();
            long id = rs.getLong(1);
            return Bd.consultar(c, "SELECT id_cliente, nombre, apellidos, correo, telefono FROM CLIENTE WHERE id_cliente = ?", id).get(0);
        }
    }

    @SuppressWarnings("unchecked")
    static Object comprar(Web.Peticion p) throws Exception {
        Map<String, Object> b = p.json();
        int cliente = Web.entero(b, "id_cliente");
        int corrida = Web.entero(b, "id_corrida");
        if (!(b.get("pasajeros") instanceof List<?> lista) || lista.isEmpty()) {
            throw new ErrorHttp(400, "Debes elegir al menos un asiento");
        }
        List<Map<String, Object>> pasajeros = new ArrayList<>();
        for (Object o : lista) {
            if (!(o instanceof Map)) throw new ErrorHttp(400, "Pasajero no valido");
            Map<String, Object> x = (Map<String, Object>) o;
            Map<String, Object> limpio = new LinkedHashMap<>();
            limpio.put("nombre", Web.texto(x, "nombre", true));
            limpio.put("asiento", Web.entero(x, "asiento"));
            limpio.put("id_tipo", Web.entero(x, "id_tipo"));
            pasajeros.add(limpio);
        }
        int folio;
        try (Connection c = bd.conectar()) {
            try (PreparedStatement ps = c.prepareStatement("CALL sp_comprar_boletos(?, ?, ?, @folio)")) {
                ps.setInt(1, cliente);
                ps.setInt(2, corrida);
                ps.setString(3, Json.escribir(pasajeros));
                ps.execute();
            }
            folio = ((Number) Bd.consultar(c, "SELECT @folio AS folio").get(0).get("folio")).intValue();
            return reserva(c, folio);
        }
    }

    static Map<String, Object> reserva(Connection c, int folio) throws Exception {
        List<Map<String, Object>> r = Bd.consultar(c, "SELECT * FROM v_reservas_saldo WHERE folio = ?", folio);
        if (r.isEmpty()) throw new ErrorHttp(404, "No existe la reserva " + folio);
        Map<String, Object> res = new LinkedHashMap<>(r.get(0));
        res.put("detalle_boletos", Bd.consultar(c,
                "SELECT * FROM v_boletos_reserva WHERE folio = ? ORDER BY num_asiento", folio));
        return res;
    }

    static Object verReserva(Web.Peticion p) throws Exception {
        try (Connection c = bd.conectar()) {
            return reserva(c, p.rutaInt("folio"));
        }
    }

    static Object cancelar(Web.Peticion p) throws Exception {
        int folio = p.rutaInt("folio");
        try (Connection c = bd.conectar()) {
            reserva(c, folio);
            try (PreparedStatement ps = c.prepareStatement("CALL sp_cancelar_reserva(?)")) {
                ps.setInt(1, folio);
                ps.execute();
            }
            return reserva(c, folio);
        }
    }

    static Object cambiarAsiento(Web.Peticion p) throws Exception {
        int boleto = p.rutaInt("id");
        int asiento = Web.entero(p.json(), "asiento");
        try (Connection c = bd.conectar()) {
            List<Map<String, Object>> b = Bd.consultar(c, "SELECT folio FROM v_boletos_reserva WHERE id_boleto = ?", boleto);
            if (b.isEmpty()) throw new ErrorHttp(404, "Ese boleto no existe");
            try (PreparedStatement ps = c.prepareStatement("CALL sp_cambiar_asiento(?, ?)")) {
                ps.setInt(1, boleto);
                ps.setInt(2, asiento);
                ps.execute();
            }
            return reserva(c, ((Number) b.get(0).get("folio")).intValue());
        }
    }
}
