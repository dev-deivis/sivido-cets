/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package acceso_datos;

import jakarta.ejb.Stateless;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import java.util.List;
import modelo.InstitucionExterna;

/**
 *
 * @author eldeivis
 */
@Stateless
public class InstitucionExternaFacade extends AbstractFacade<InstitucionExterna> {

    @PersistenceContext(unitName = "mx.edu.itoaxaca.sividocets-ejbPU")
    private EntityManager em;

    @Override
    protected EntityManager getEntityManager() {
        return em;
    }

    public InstitucionExternaFacade() {
        super(InstitucionExterna.class);
    }

    // HU-7.2: instituciones a las que se puede enviar un historial (solo las activas)
    public List<InstitucionExterna> buscarActivas() {
        return getEntityManager()
                .createQuery("SELECT i FROM InstitucionExterna i WHERE i.activa = TRUE "
                        + "ORDER BY i.nombreInstitucion", InstitucionExterna.class)
                .getResultList();
    }
}
