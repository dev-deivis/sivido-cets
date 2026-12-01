package ln;

import acceso_datos.InstitucionExternaFacade;
import acceso_datos.IntercambioExternoFacade;
import acceso_datos.PerfilClinicoFacade;
import acceso_datos.RegistroDonacionFacade;
import acceso_datos.UsuarioFacade;
import jakarta.ejb.EJB;
import jakarta.ejb.LocalBean;
import jakarta.ejb.Stateless;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Date;
import java.util.List;
import modelo.InstitucionExterna;
import modelo.IntercambioExterno;
import modelo.PerfilClinico;
import modelo.RegistroDonacion;
import modelo.Usuario;

/**
 * HU-7.2 Envío del historial de donación a una institución externa (D22: opción A, envío simulado).
 * No hay institución real con endpoint, así que el paquete mínimo se arma aquí como JSON, se registra en
 * IntercambioExterno (log) y el controller lo entrega como descarga. Va aparte de LnDonacion para no crear
 * dependencias circulares: usa las facades directamente.
 */
@Stateless
@LocalBean
public class LnInteroperabilidad {

    private static final ZoneId ZONA = ZoneId.of("America/Mexico_City");
    private static final String ENVIADO = "Enviado";

    @EJB
    private UsuarioFacade usuarioF;

    @EJB
    private PerfilClinicoFacade perfilF;

    @EJB
    private RegistroDonacionFacade registroF;

    @EJB
    private InstitucionExternaFacade institucionF;

    @EJB
    private IntercambioExternoFacade intercambioF;

    // Instituciones activas para el combo de la ficha del donador
    public List<InstitucionExterna> listarInstitucionesActivas() {
        return institucionF.buscarActivas();
    }

    // Log de intercambios del donador (fecha, institución, estatus), el más reciente primero
    public List<IntercambioExterno> obtenerIntercambios(Usuario donador) {
        if (donador == null || donador.getId() == null) {
            return List.of();
        }
        Usuario usuario = usuarioF.find(donador.getId());
        return usuario == null ? List.of() : intercambioF.buscarPorDonador(usuario);
    }

    // Por qué no se puede enviar el historial (null = se puede). Mismo patrón que LnDonacion.motivoRechazoDonacion (D18).
    // Los tres rechazos de la HU: sin consentimiento, institución inactiva y sin donaciones.
    public String motivoRechazoEnvio(Usuario donador, InstitucionExterna institucion) {
        Usuario usuario = donador == null || donador.getId() == null ? null : usuarioF.find(donador.getId());
        if (usuario == null) {
            return "Selecciona al donador.";
        }
        InstitucionExterna destino = institucion == null || institucion.getId() == null ? null
                : institucionF.find(institucion.getId());
        if (destino == null) {
            return "Elige la institución a la que se enviará el historial.";
        }
        if (!usuario.getConsentimientoInteroperabilidad()) {
            return "El donador no autorizó compartir su historial con instituciones externas.";
        }
        if (!destino.getActiva()) {
            return "La institución seleccionada no está activa.";
        }
        if (registroF.buscarPorDonador(usuario).isEmpty()) {
            return "El donador no tiene donaciones registradas en el CETS.";
        }
        return null;
    }

    // HU-7.2 Envía el historial: valida, arma el paquete mínimo y deja el renglón en el log, todo en una transacción.
    // Regresa el JSON del paquete, o null si se rechazó (sin renglón en el log; el motivo está en motivoRechazoEnvio).
    public String enviarHistorial(Usuario donador, InstitucionExterna institucion) {
        if (motivoRechazoEnvio(donador, institucion) != null) {
            return null;
        }
        Usuario usuario = usuarioF.find(donador.getId());
        InstitucionExterna destino = institucionF.find(institucion.getId());
        String paquete = armarPaquete(usuario);

        IntercambioExterno intercambio = new IntercambioExterno();
        intercambio.setFechaIntercambio(new Date());
        intercambio.setDireccion(ENVIADO);
        intercambio.setEstatus(ENVIADO);
        intercambio.setInstitucionExternaid(destino);
        intercambio.setUsuarioid(usuario);
        intercambioF.create(intercambio);
        // Referencias inversas (#35): sin esto el caché compartido deja las listas desactualizadas
        if (usuario.getIntercambioExternoList() != null) {
            usuario.getIntercambioExternoList().add(intercambio);
        }
        if (destino.getIntercambioExternoList() != null) {
            destino.getIntercambioExternoList().add(intercambio);
        }
        return paquete;
    }

    // Nombre del archivo que descarga el CETS: sivido-historial-<id>.json (sin datos personales)
    public String nombreArchivo(Usuario donador) {
        return "sivido-historial-" + donador.getId() + ".json";
    }

    // Paquete mínimo: identificador SIVIDO, tipo de sangre y fechas de donación del CETS. Nunca nombre, teléfono,
    // correo ni ubicación. El JSON se arma a mano: el módulo EJB no incluye una librería JSON y los valores son
    // un número, el tipo de sangre (A, B, AB u O con + o -) y fechas yyyy-MM-dd, que no necesitan escape.
    private String armarPaquete(Usuario usuario) {
        PerfilClinico perfil = perfilF.find(usuario.getId());
        String tipo = perfil == null || perfil.getTipoSanguineo() == null || perfil.getFactorRh() == null
                ? null : perfil.getTipoSanguineo() + perfil.getFactorRh();

        StringBuilder json = new StringBuilder();
        json.append("{\n");
        json.append("  \"identificadorSivido\": ").append(usuario.getId()).append(",\n");
        json.append("  \"tipoSanguineo\": ").append(tipo == null ? "null" : "\"" + tipo + "\"").append(",\n");
        json.append("  \"fechasDonacion\": [");
        List<RegistroDonacion> donaciones = registroF.buscarPorDonador(usuario);
        for (int i = 0; i < donaciones.size(); i++) {
            json.append(i == 0 ? "\n" : ",\n");
            json.append("    \"").append(aLocalDate(donaciones.get(i).getFechaDonacion())).append("\"");
        }
        json.append(donaciones.isEmpty() ? "]\n" : "\n  ]\n");
        json.append("}\n");
        return json.toString();
    }

    private LocalDate aLocalDate(Date fecha) {
        if (fecha instanceof java.sql.Date) {
            return ((java.sql.Date) fecha).toLocalDate();
        }
        return fecha.toInstant().atZone(ZONA).toLocalDate();
    }
}
