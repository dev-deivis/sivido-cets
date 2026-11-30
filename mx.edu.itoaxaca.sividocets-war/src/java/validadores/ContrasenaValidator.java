package validadores;

import jakarta.ejb.EJB;
import jakarta.enterprise.context.Dependent;
import jakarta.faces.component.UIComponent;
import jakarta.faces.context.FacesContext;
import jakarta.faces.validator.FacesValidator;
import jakarta.faces.validator.ValidatorException;
import ln.LnCuentas;

/** Fuerza de la contraseña al crear cuenta (HU-1.1). La regla es de LnCuentas.contrasenaValida. */
@Dependent
@FacesValidator(value = "contrasenaValidator", managed = true)
public class ContrasenaValidator extends ValidadorBase {

    @EJB
    private LnCuentas lnCuentas;

    @Override
    protected void validar(FacesContext contexto, UIComponent comp, Object valor) throws ValidatorException {
        // Sin trim: los espacios cuentan como parte de la contraseña
        if (!lnCuentas.contrasenaValida(valor.toString())) {
            throw error("La contraseña debe tener al menos 8 caracteres, con mayúscula, minúscula, número y símbolo");
        }
    }
}
