package controller;

import jakarta.ejb.EJB;
import jakarta.faces.application.FacesMessage;
import jakarta.faces.context.FacesContext;
import jakarta.faces.view.ViewScoped;
import jakarta.inject.Inject;
import jakarta.inject.Named;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.Serializable;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import ln.LnDonacion;
import ln.LnInteroperabilidad;
import ln.LnPanelCETS;
import modelo.HistorialClinico;
import modelo.HistorialExterno;
import modelo.InstitucionExterna;
import modelo.IntercambioExterno;
import modelo.PersonalCETS;
import modelo.RegistroDonacion;
import modelo.SolicitudReposicion;
import modelo.Usuario;
import org.primefaces.PrimeFaces;
import org.primefaces.model.DefaultStreamedContent;
import org.primefaces.model.StreamedContent;

/**
 * Controller del paquete donaciones (ControlDonacion → LnDonacion).
 * Vistas: cets/capturarDonacion (HU-5.1) y cets/donadores (HU-5.4, HU-7.3, HU-7.2).
 * HU-7.2 (envío del historial a una institución externa) usa LnInteroperabilidad.
 * La vista llena las entidades: #{donacionController.registro.campo} y .criterio.nombreCompleto.
 *
 * @author Galilea
 */
@Named
@ViewScoped
public class DonacionController implements Serializable {

    private static final long serialVersionUID = 1L;

    @EJB
    private LnDonacion lnDonacion;

    @EJB
    private LnPanelCETS lnPanelCETS;          // HU-5.1: combo de solicitudes activas (HU-6.2)

    @EJB
    private LnInteroperabilidad lnInteroperabilidad;   // HU-7.2: envío del historial a instituciones externas

    @Inject
    private SesionController sesion;

    // HU-5.1 Entidad que llena capturarDonacion (?donador= llena registro.usuarioid.id)
    private RegistroDonacion registro;

    // HU-5.4 Búsqueda (criterio.nombreCompleto = texto) y donador seleccionado (?id= llena donador.id)
    private Usuario criterio;
    private Usuario donador;

    private List<Usuario> resultados;
    private List<HistorialExterno> historialExterno;
    private List<SolicitudReposicion> solicitudesActivas;

    // HU-5.4 (3 y 4): historial y elegibilidad del donador seleccionado (LnDonacion, HU-5.2 / 5.3)
    private List<RegistroDonacion> historial;
    private RegistroDonacion ultimaDonacion;
    private Date proximaFecha;
    private boolean exclusionPermanente;
    private boolean puedeDonar;

    // D18: por qué no se puede registrar la donación (null = se puede). Lo decide LnDonacion.
    private String motivoRechazo;

    // #13: la vista llena exclusion.diagnostico (motivo); exclusionRegistrada = registro ya guardado
    private HistorialClinico exclusion;
    private HistorialClinico exclusionRegistrada;

    // HU-7.2: la vista llena institucionEnvio.id (combo); instituciones activas y log de intercambios del donador.
    // El paquete enviado se guarda como texto (no como StreamedContent, que no es Serializable) para la descarga.
    private InstitucionExterna institucionEnvio = new InstitucionExterna();
    private List<InstitucionExterna> institucionesActivas = new ArrayList<>();
    private List<IntercambioExterno> intercambios = new ArrayList<>();
    private String paqueteJson;
    private String nombreArchivoEnvio;

    public DonacionController() {
        registro = new RegistroDonacion();
        registro.setUsuarioid(new Usuario());
        registro.setSolicitudReposicionid(new SolicitudReposicion());
        registro.setFechaDonacion(new Date());
        criterio = new Usuario();
        donador = new Usuario();
        nuevaExclusion();
    }

    private void nuevaExclusion() {
        exclusion = new HistorialClinico();
        exclusion.setUsuarioid(new Usuario());
    }

    // HU-5.4 (1 buscar → 1.1 buscarDonador)
    public void buscarDonador() throws IOException {
        if (!sesionCETSValida()) {
            return;
        }
        resultados = lnDonacion.buscarDonador(criterio);
        if (resultados.isEmpty()) {
            aviso("No se encontraron donadores con ese nombre o correo.");
        }
    }

    // HU-5.4 (2.1 mostrar) + HU-7.3 (1.1 obtenerHistorialExterno). f:viewAction de donadores?id=
    public void seleccionarDonador() throws IOException {
        if (!sesionCETSValida()) {
            return;
        }
        donador = lnDonacion.obtenerDonador(donador);
        if (donador == null) {
            donador = new Usuario();
            return;
        }
        historialExterno = lnDonacion.obtenerHistorialExterno(donador);
        historial = lnDonacion.obtenerHistorial(donador);                    // HU-5.4 (3) → HU-5.2
        ultimaDonacion = lnDonacion.obtenerElegibilidad(donador);            // HU-5.4 (4) → HU-5.3
        proximaFecha = lnDonacion.obtenerProximaFecha(ultimaDonacion);
        exclusionPermanente = lnDonacion.verificarExclusion(donador);
        puedeDonar = lnDonacion.esElegible(donador);
        motivoRechazo = lnDonacion.motivoRechazoDonacion(donador, null);     // D18: botón "Registrar donación" de la ficha
        exclusionRegistrada = lnDonacion.obtenerExclusion(donador);          // #13: motivo y fecha de la exclusión
        institucionesActivas = lnInteroperabilidad.listarInstitucionesActivas();   // HU-7.2
        intercambios = lnInteroperabilidad.obtenerIntercambios(donador);           // HU-7.2: log del donador
    }

    // HU-7.2 Enviar historial (simulado, D22). La vista llena institucionEnvio.id. Si el Ln lo rechaza, muestra el motivo
    // y no deja renglón en el log; si lo envía, avisa a la vista (callback "enviado") para que descargue el JSON.
    public void enviarHistorial() throws IOException {
        if (!sesionCETSValida()) {
            return;
        }
        paqueteJson = lnInteroperabilidad.enviarHistorial(donador, institucionEnvio);
        if (paqueteJson == null) {
            error(lnInteroperabilidad.motivoRechazoEnvio(donador, institucionEnvio));
        } else {
            nombreArchivoEnvio = lnInteroperabilidad.nombreArchivo(donador);
            FacesContext.getCurrentInstance().addMessage(null, new FacesMessage(FacesMessage.SEVERITY_INFO,
                    "Historial enviado a " + nombreInstitucionEnvio() + ". Quedó registrado en el log de intercambios.", null));
            PrimeFaces.current().ajax().addCallbackParam("enviado", true);
        }
        intercambios = lnInteroperabilidad.obtenerIntercambios(donador);
    }

    private String nombreInstitucionEnvio() {
        for (InstitucionExterna i : institucionesActivas) {
            if (i.getId() != null && i.getId().equals(institucionEnvio.getId())) {
                return i.getNombreInstitucion();
            }
        }
        return "la institución seleccionada";
    }

    // #13 Marcar exclusión permanente (diálogo de la ficha). La vista llena exclusion.diagnostico (motivo);
    // aquí se agregan el donador de la ficha y el personal en sesión.
    public void marcarExclusion() throws IOException {
        if (!sesionCETSValida()) {
            return;
        }
        PersonalCETS personal = sesion.getUsuario().getPersonalCETS();
        exclusion.setUsuarioid(donador);
        exclusion.setPersonalCETSUsuarioid(personal != null ? personal : new PersonalCETS(sesion.getUsuario().getId()));
        boolean marcado = lnPanelCETS.marcarExclusionPermanente(exclusion);
        if (marcado) {
            FacesContext.getCurrentInstance().addMessage(null, new FacesMessage(FacesMessage.SEVERITY_INFO,
                    "Exclusión permanente registrada. El donador ya no puede registrar donaciones.", null));
        } else {
            error("No se pudo marcar la exclusión: escribe un motivo de hasta 200 caracteres y verifica que el donador no esté ya excluido.");
        }
        nuevaExclusion();
        seleccionarDonador();                                                // refresca la ficha con el estado real
    }

    // HU-5.1 f:viewAction de capturarDonacion?donador=: muestra el nombre del donador elegido
    public void cargarDonadorCaptura() throws IOException {
        if (!sesionCETSValida()) {
            return;
        }
        if (registro.getUsuarioid().getId() != null) {
            donador = lnDonacion.obtenerDonador(registro.getUsuarioid());
            if (donador == null) {
                donador = new Usuario();
                registro.getUsuarioid().setId(null);
            }
            actualizarMotivo();
        }
    }

    // D18: recalcula el motivo de rechazo del donador y la solicitud elegidos (también lo llama el p:ajax)
    public void actualizarMotivo() {
        motivoRechazo = registro.getUsuarioid().getId() == null ? null
                : lnDonacion.motivoRechazoDonacion(registro.getUsuarioid(), registro.getSolicitudReposicionid());
    }

    // HU-5.1 Elegir al donador desde los resultados de la búsqueda en capturarDonacion
    public void elegirDonador(Usuario u) {
        registro.getUsuarioid().setId(u.getId());
        donador = u;
        resultados = null;
        actualizarMotivo();
    }

    // HU-5.1 (1.1) registrarDonacion. Navega de capturarDonacion a donadores (con la ficha del donador)
    public String registrarDonacion() throws IOException {
        if (!sesionCETSValida()) {
            return null;
        }
        Integer donadorId = registro.getUsuarioid().getId();
        if (donadorId == null) {
            error("Selecciona al donador.");
            return null;
        }
        PersonalCETS personal = sesion.getUsuario().getPersonalCETS();
        registro.setPersonalCETSUsuarioid(personal != null ? personal : new PersonalCETS(sesion.getUsuario().getId()));
        boolean valido = lnDonacion.registrarDonacion(registro);
        if (!valido) {
            String motivo = lnDonacion.motivoRechazoDonacion(registro);
            error("No se pudo registrar la donación. " + (motivo == null
                    ? "Revisa el donador y que la fecha no sea futura." : motivo));
            return null;
        }
        FacesContext ctx = FacesContext.getCurrentInstance();
        ctx.getExternalContext().getFlash().setKeepMessages(true);
        SolicitudReposicion ligada = registro.getSolicitudReposicionid();    // #12: el Ln la dejó Atendida
        String texto = ligada != null && ligada.getId() != null
                ? "Donación registrada. La solicitud " + ligada.getFolioCETS() + " pasó a Atendida."
                : "Donación registrada";
        ctx.addMessage(null, new FacesMessage(FacesMessage.SEVERITY_INFO, texto, null));
        return "/vista/cets/donadores?faces-redirect=true&id=" + donadorId;
    }

    public List<SolicitudReposicion> getSolicitudesActivas() {
        if (solicitudesActivas == null) {
            solicitudesActivas = lnPanelCETS.listarSolicitudesActivas();
        }
        return solicitudesActivas;
    }

    public Date getHoy() {
        return new Date();
    }

    // HU-1.4 Contacto enmascarado en el panel
    public String enmascararCorreo(String correo) {
        if (correo == null || !correo.contains("@")) {
            return "";
        }
        return correo.charAt(0) + "•••" + correo.substring(correo.indexOf('@'));
    }

    public String enmascararTelefono(String tel) {
        if (tel == null || tel.length() < 4) {
            return "•••";
        }
        return "••• ••• ••" + tel.substring(tel.length() - 2);
    }

    // f:viewAction corre antes que el preRenderView de plantillaInstitucional: se verifica la sesión CETS aquí
    // para no consultar la BD sin ella (verificarCETS redirige al login institucional), como PanelCetsController.
    private boolean sesionCETSValida() throws IOException {
        sesion.verificarCETS();
        return !FacesContext.getCurrentInstance().getResponseComplete();
    }

    private void error(String texto) {
        FacesContext.getCurrentInstance().addMessage(null,
                new FacesMessage(FacesMessage.SEVERITY_ERROR, texto, null));
    }

    private void aviso(String texto) {
        FacesContext.getCurrentInstance().addMessage(null,
                new FacesMessage(FacesMessage.SEVERITY_WARN, texto, null));
    }

    public HistorialClinico getExclusion() {
        return exclusion;
    }

    public void setExclusion(HistorialClinico exclusion) {
        this.exclusion = exclusion;
    }

    public HistorialClinico getExclusionRegistrada() {
        return exclusionRegistrada;
    }

    public RegistroDonacion getRegistro() {
        return registro;
    }

    public void setRegistro(RegistroDonacion registro) {
        this.registro = registro;
    }

    public Usuario getCriterio() {
        return criterio;
    }

    public void setCriterio(Usuario criterio) {
        this.criterio = criterio;
    }

    public Usuario getDonador() {
        return donador;
    }

    public void setDonador(Usuario donador) {
        this.donador = donador;
    }

    public List<Usuario> getResultados() {
        return resultados;
    }

    public List<RegistroDonacion> getHistorial() {
        return historial;
    }

    public RegistroDonacion getUltimaDonacion() {
        return ultimaDonacion;
    }

    public Date getProximaFecha() {
        return proximaFecha;
    }

    public boolean isExclusionPermanente() {
        return exclusionPermanente;
    }

    public boolean isPuedeDonar() {
        return puedeDonar;
    }

    public String getMotivoRechazo() {
        return motivoRechazo;
    }

    public boolean isSinDonaciones() {
        return historial == null || historial.isEmpty();
    }

    public List<HistorialExterno> getHistorialExterno() {
        return historialExterno;
    }

    public InstitucionExterna getInstitucionEnvio() {
        return institucionEnvio;
    }

    public void setInstitucionEnvio(InstitucionExterna institucionEnvio) {
        this.institucionEnvio = institucionEnvio;
    }

    public List<InstitucionExterna> getInstitucionesActivas() {
        return institucionesActivas;
    }

    public List<IntercambioExterno> getIntercambios() {
        return intercambios;
    }

    // HU-7.2 Descarga del paquete (p:fileDownload del botón oculto, que se pulsa tras el envío). El Ln armó el JSON;
    // aquí solo se entrega. Null si todavía no se envió nada.
    public StreamedContent getArchivoEnvio() {
        if (paqueteJson == null) {
            return null;
        }
        byte[] bytes = paqueteJson.getBytes(StandardCharsets.UTF_8);
        return DefaultStreamedContent.builder()
                .name(nombreArchivoEnvio)
                .contentType("application/json")
                .contentLength((long) bytes.length)
                .stream(() -> new ByteArrayInputStream(bytes))
                .build();
    }
}
