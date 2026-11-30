package controller;

import jakarta.ejb.EJB;
import jakarta.enterprise.context.RequestScoped;
import jakarta.faces.application.FacesMessage;
import jakarta.faces.context.FacesContext;
import jakarta.inject.Inject;
import jakarta.inject.Named;
import ln.LnCuentas;
import modelo.Usuario;

/**
 * Controller del paquete cuentasUsuario (ControlCuentas → LnCuentas).
 * La vista llena directamente la entidad: #{cuentasController.usuario.campo}.
 *
 * @author eldeivis
 */
@Named
@RequestScoped
public class CuentasController {

    @EJB
    private LnCuentas lnCuentas;

    @Inject
    private SesionController sesion;

    // Entidad que llena la vista (usuario.passwordHash llega en texto plano)
    private Usuario usuario = new Usuario();

    // Campos propios de la vista: no son atributos de Usuario (la confirmación la compara ConfirmacionContrasenaValidator)
    private String confirmacion;
    private boolean aceptaAviso;

    // HU-1.1 Alta inicial. Formato de correo, contraseña, confirmación y teléfono los validan los
    // validadores JSF de la vista (D20); el Ln los vuelve a revisar y solo el correo repetido llega hasta aquí.
    public String registrarUsuario() {
        if (!aceptaAviso) {
            error("Debes aceptar el aviso de privacidad");
            return null;
        }
        boolean valido = lnCuentas.registrarUsuario(usuario);
        if (valido) {
            return "/vista/cuentas/iniciarSesion?faces-redirect=true";
        }
        error("No se pudo crear la cuenta: revisa tus datos o el correo ya está registrado");
        return null;
    }

    // HU-1.2 Autenticación
    public String iniciarSesion() {
        Usuario autenticado = lnCuentas.iniciarSesion(usuario);
        if (autenticado != null) {
            sesion.iniciar(autenticado, "usuario");
            return "/vista/notificaciones/notificaciones?faces-redirect=true";
        }
        error("Correo o contraseña incorrectos");
        return null;
    }

    private void error(String texto) {
        FacesContext.getCurrentInstance().addMessage(null,
                new FacesMessage(FacesMessage.SEVERITY_ERROR, texto, null));
    }

    public Usuario getUsuario() {
        return usuario;
    }

    public void setUsuario(Usuario usuario) {
        this.usuario = usuario;
    }

    public String getConfirmacion() {
        return confirmacion;
    }

    public void setConfirmacion(String confirmacion) {
        this.confirmacion = confirmacion;
    }

    public boolean isAceptaAviso() {
        return aceptaAviso;
    }

    public void setAceptaAviso(boolean aceptaAviso) {
        this.aceptaAviso = aceptaAviso;
    }
}
