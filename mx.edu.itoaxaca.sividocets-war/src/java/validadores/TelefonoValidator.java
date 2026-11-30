package validadores;

import jakarta.ejb.EJB;
import jakarta.enterprise.context.Dependent;
import jakarta.faces.component.UIComponent;
import jakarta.faces.context.FacesContext;
import jakarta.faces.validator.FacesValidator;
import jakarta.faces.validator.ValidatorException;
import ln.LnCuentas;

/** Teléfono de contacto de 10 dígitos (HU-1.1, D21). La regla es de LnCuentas.telefonoValido. */
@Dependent
@FacesValidator(value = "telefonoValidator", managed = true)
public class TelefonoValidator extends ValidadorBase {

    @EJB
    private LnCuentas lnCuentas;

    @Override
    protected void validar(FacesContext contexto, UIComponent comp, Object valor) throws ValidatorException {
        if (!lnCuentas.telefonoValido(texto(valor))) {
            throw error("El teléfono debe tener 10 dígitos, sin espacios ni guiones");
        }
    }
}
