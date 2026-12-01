/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package acceso_datos;

import jakarta.ejb.Stateless;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import java.util.List;
import modelo.IntercambioExterno;
import modelo.Usuario;

/**
 *
 * @author eldeivis
 */
@Stateless
public class IntercambioExternoFacade extends AbstractFacade<IntercambioExterno> {

    @PersistenceContext(unitName = "mx.edu.itoaxaca.sividocets-ejbPU")
    private EntityManager em;

    @Override
    protected EntityManager getEntityManager() {
        return em;
    }

    public IntercambioExternoFacade() {
        super(IntercambioExterno.class);
    }

    // HU-7.2: log de intercambios del donador, el más reciente primero
    public List<IntercambioExterno> buscarPorDonador(Usuario u) {
        return getEntityManager()
                .createQuery("SELECT i FROM IntercambioExterno i WHERE i.usuarioid = :u "
                        + "ORDER BY i.fechaIntercambio DESC, i.id DESC", IntercambioExterno.class)
                .setParameter("u", u)
                .getResultList();
    }
}
