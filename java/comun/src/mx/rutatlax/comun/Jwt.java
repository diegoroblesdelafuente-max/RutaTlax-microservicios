package mx.rutatlax.comun;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.Map;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

public final class Jwt {

    private Jwt() {}

    private static final Base64.Encoder ENC = Base64.getUrlEncoder().withoutPadding();
    private static final Base64.Decoder DEC = Base64.getUrlDecoder();

    public static String crear(Map<String, Object> datos, String secreto, long segundos) {
        long ahora = System.currentTimeMillis() / 1000;
        Map<String, Object> claims = new LinkedHashMap<>(datos);
        claims.put("iat", ahora);
        claims.put("exp", ahora + segundos);
        String cabecera = b64("{\"alg\":\"HS256\",\"typ\":\"JWT\"}");
        String cuerpo = b64(Json.escribir(claims));
        String firma = ENC.encodeToString(hmac(cabecera + "." + cuerpo, secreto));
        return cabecera + "." + cuerpo + "." + firma;
    }

    public static Map<String, Object> verificar(String token, String secreto) {
        if (token == null) throw new Web.ErrorHttp(401, "Falta el token de sesion");
        String[] p = token.split("\\.");
        if (p.length != 3) throw new Web.ErrorHttp(401, "Token mal formado");
        byte[] esperada = hmac(p[0] + "." + p[1], secreto);
        byte[] recibida;
        try {
            recibida = DEC.decode(p[2]);
        } catch (IllegalArgumentException e) {
            throw new Web.ErrorHttp(401, "Token mal formado");
        }
        if (!MessageDigest.isEqual(esperada, recibida)) throw new Web.ErrorHttp(401, "Token con firma no valida");
        Map<String, Object> claims = Json.objeto(new String(DEC.decode(p[1]), StandardCharsets.UTF_8));
        Object exp = claims.get("exp");
        if (!(exp instanceof Number n) || n.longValue() < System.currentTimeMillis() / 1000) {
            throw new Web.ErrorHttp(401, "La sesion expiro, vuelve a iniciar sesion");
        }
        return claims;
    }

    public static String deCabecera(String authorization) {
        if (authorization == null || !authorization.startsWith("Bearer ")) return null;
        return authorization.substring(7).trim();
    }

    private static String b64(String s) {
        return ENC.encodeToString(s.getBytes(StandardCharsets.UTF_8));
    }

    private static byte[] hmac(String datos, String secreto) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(secreto.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            return mac.doFinal(datos.getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }
}
