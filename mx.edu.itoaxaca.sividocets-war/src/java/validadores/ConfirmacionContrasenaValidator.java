package validadores;

import jakarta.enterprise.context.Dependent;
import jakarta.faces.component.UIComponent;
import jakarta.faces.component.UIInput;
import jakarta.faces.context.FacesContext;
import jakarta.faces.validator.FacesValidator;
import jakarta.faces.validator.ValidatorException;

/**
 * Confirmación de la contraseña (HU-1.1). El campo contraseña llega por
 * <f:attribute name="contrasena" value="#{contrasenaComp}"/>, igual que el tipo en DiasEsperaValidator.
 * Solo compara los dos campos de la vista, así que no consulta ningún Ln.
 */
@Dependent
@FacesValidator(value = "confirmacionContrasenaValidator", managed = true)
public class ConfirmacionContrasenaValidator extends ValidadorBase {

    @Override
    protected void validar(FacesContext contexto, UIComponent comp, Object valor) throws ValidatorException {
        if (!valor.toString().equals(contrasena(comp))) {
            throw error("Las contraseñas no coinciden");
        }
    }

    // Valor del campo contraseña: el enviado si aún no se validó; si no, el valor local ya validado
    private String contrasena(UIComponent comp) {
        Object campo = comp.getAttributes().get("contrasena");
        if (!(campo instanceof UIInput)) {
            return null;
        }
        UIInput entrada = (UIInput) campo;
        Object valor = entrada.getSubmittedValue() != null ? entrada.getSubmittedValue() : entrada.getValue();
        return valor == null ? null : valor.toString();
    }
}
