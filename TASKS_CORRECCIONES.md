# SIVIDO — Correcciones para que las HU coincidan con el sistema

Origen: comparación del PDF `Espec_Epicas_HU_Cronograma_Eq.GatitosLinuxeros.pdf` contra el código y las vistas de `main`
(2026-11-26). Se va a verificar en la entrega que las historias de usuario coincidan con lo implementado.

Reglas de siempre: rama nueva desde `main` actualizada, `Ln` delgado (el controller solo llama al Ln), la entidad viaja
completa. Tras cualquier script SQL: Run. Nunca `restart-domain`.

Validaciones de captura (D20): la regla vive en el Ln como método público que regresa boolean; la vista la usa con una clase
`@FacesValidator` del paquete `validadores` (`@Dependent` + `managed=true` + `@EJB`, hereda de `ValidadorBase`) y
`<f:validator validatorId="..."/>` con su `p:message`. Nada de métodos `v*` ni mensajes de validación en el controller.

Ramas (una por tarea, para que no choquen entre sí):
- Tarea 1: `feature/hu-contrasena-correo`
- Tarea 2: `feature/hu-contacto-familiar`
- Tarea 3: `feature/hu-7-2-intercambio`
- Tarea 4: `feature/hu-enlace-notificacion`

| # | Tarea | HU | Esfuerzo | Responsable |
|---|---|---|---|---|
| 1 | Validar contraseña y correo al crear cuenta (hecha, D21) | HU-1.1 | Chico | [Galilea] → [Diego] |
| 2 | Revelar nombre y contacto del donador al familiar tras confirmar interés (hecha, D19) | HU-1.4, HU-3.3 | **Grande** | [DAVID] |
| 3 | Envío de historial a la institución externa con log (hecha, D22) | HU-7.2 | Mediano (o documentar) | [Alex] |
| 4 | Enlace a la publicación en la notificación (hecha) | HU-3.1 | Chico | [Diego] |
| 5 | HU nuevas para el PDF (constancia, exclusión permanente) | — | Documento | |
| 6 | Ajustes de redacción del PDF (estatus, login) (hecha) | HU-1.2, HU-2.3, HU-6.4 | Documento | |

---

## Tarea 1 — Validar contraseña y correo (HU-1.1) — [Diego]

**La HU pide:** contraseña de mínimo 8 caracteres con mayúsculas, minúsculas, números y símbolos; el sistema impide la
captura si falta un dato o el correo tiene formato inválido.

**Estado:** hecha en `feature/hu-contrasena-correo` por [Diego] (teléfono: 10 dígitos, D21). Lo de abajo describe el estado antes de implementarla.

**Hoy:** `crearCuenta.xhtml` ya valida el correo con `correoValidator` (existe `LnCuentas.correoValido`). La contraseña, su
confirmación y el teléfono siguen sin validar, y la lista de reglas no menciona el símbolo.
`CuentasController.registrarUsuario()` solo revisa que las dos contraseñas coincidan y el aviso de privacidad;
`LnCuentas.registrarUsuario(Usuario)` solo revisa que el correo no exista. Con la contraseña `a` se crea la cuenta.

**Qué hacer:**
- [x] `LnCuentas`: agregar solo `contrasenaValida(String)` con la regex `^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,}$`.
      `correoValido` ya existe: no lo dupliques.
- [x] `LnCuentas.registrarUsuario`: regresar `false` si `correoValido` o `contrasenaValida` fallan (el backend valida aunque la vista se salte).
- [x] `validadores/ContrasenaValidator` (`"contrasenaValidator"`): llama a `lnCuentas.contrasenaValida`. Mensaje: "La contraseña
      debe tener al menos 8 caracteres, con mayúscula, minúscula, número y símbolo".
- [x] `validadores/ConfirmacionContrasenaValidator`: compara con el campo contraseña recibido por `binding` + `<f:attribute name="contrasena" .../>`,
      igual que `DiasEsperaValidator` con el tipo. Mensaje: "Las contraseñas no coinciden". Quitar esa comparación de `CuentasController.registrarUsuario`.
- [x] Teléfono (decidir con el equipo): si la regla es 10 dígitos, `LnCuentas.telefonoValido` + `TelefonoValidator` con el mismo patrón;
      anotarlo en `TASKS.md` sección 9.
- [x] `crearCuenta.xhtml`: `f:validator` en contraseña, confirmación (y teléfono si aplica), cada uno con su `p:message`; agregar
      "Al menos un símbolo" a la lista de reglas.
- [x] `CuentasController`: no agregar métodos `v*`; solo muestra el mensaje general si el Ln regresa `false`. Mantener "Ese correo
      ya está registrado" y el aviso de privacidad.
- [x] No cambiar el login: las cuentas de prueba ya cumplen la regla y la validación solo aplica al registrar.

**Terminado cuando:**
- Contraseña `abc` → no crea la cuenta y dice por qué. `Abcdefg1` (sin símbolo) → no. `Abcdef1!` → sí.
- Contraseñas distintas → "Las contraseñas no coinciden" junto al campo de confirmación.
- Los mensajes salen junto a cada campo, no arriba.
- Correo `juan@` → no. Correo repetido → "Ese correo ya está registrado".
- SQL: la cuenta nueva guarda hash de 64 caracteres.

---

## Tarea 2 — Revelar contacto del donador al familiar (HU-1.4 y HU-3.3) — [DAVID]

**Estado:** hecha (D19). Vista `solicitudes/interesados?id=N` con `LnSolicitud.obtenerInteresados` y `obtenerSolicitudPropia`; en miPerfil queda un solo toggle, "Compartir mi contacto solo cuando yo confirme interés", ligado a `consentimientoContacto`. Lo de abajo describe el estado antes de implementarla.

**La HU pide:**
- HU-3.3: "La identidad y datos de contacto del donador se revelan al familiar únicamente tras esta confirmación voluntaria."
- HU-1.4: el teléfono y correo se muestran al familiar únicamente si el donador se postula de manera activa, voluntaria y con
  consentimiento expreso; en listas generales siguen ocultos.

**Hoy:** `Usuario.consentimientoContacto` se guarda desde `miPerfil` (opt-in, apagado por defecto, D13) pero no lo usa ninguna
otra vista. Ninguna pantalla del familiar muestra datos del donador, así que la parte de "revelar tras confirmar" no existe.

**Diseño propuesto (decidir antes de empezar):**
- En `misSolicitudes` (o en una vista de detalle de la solicitud del familiar), cada solicitud suya muestra los donadores que
  confirmaron interés (`Interes`).
- Siempre: nombre y tipo de sangre. Teléfono y correo **solo si** el donador tiene `consentimientoContacto = true`; si no,
  el texto "Este donador no compartió su contacto".
- Solo el familiar creador de la solicitud lo ve (comparar el id del usuario en sesión con el creador, como en `obtenerConstancia`).
- Nunca ubicación, y nunca mostrar `passwordHash` ni la entidad completa en la vista: pintar solo los campos que se necesitan
  (cuidado con lo que ya anotamos en la inconsistencia #40).
- El toggle de `miPerfil` "Compartir mi contacto solo cuando yo confirme interés" (se quitó el deshabilitado; quedó uno solo, D19): decidir si se
  habilita usando `consentimientoContacto` o si se deja el texto actual y se aclara en el aviso.

**Qué hacer:**
- [x] Decidir el diseño de arriba con el equipo y anotarlo en la sección 9 de `TASKS.md` (D19).
- [x] `LnSolicitud`: método nuevo `obtenerInteresados(SolicitudReposicion s, Usuario familiar)` que valida que el familiar es
      el creador y regresa los `Interes` de la solicitud. Usar `InteresFacade.buscarPorSolicitud` directamente (no inyectar
      `LnNotificacion`/`LnPanelCETS` para no crear una dependencia circular).
- [x] `SolicitudController`: cargar los interesados de la solicitud seleccionada y exponer solo lo necesario.
- [x] Vista del familiar: tarjeta "Donadores que confirmaron interés" con la regla de consentimiento.
- [x] Tests con el donador 903 (O−) en la solicitud 901, con el consentimiento apagado y encendido.
- [x] Actualizar `TASKS.md` (HU-1.4, HU-3.3, casillas de la sección 8) y anotar el método nuevo como pendiente del `.vpp`.

**Terminado cuando:**
- Con el consentimiento apagado, el familiar ve nombre y tipo de sangre y el aviso de que no compartió su contacto.
- Con el consentimiento encendido, ve también teléfono y correo.
- Otro familiar (que no creó la solicitud) no ve nada. Sin sesión redirige al login.
- En Ctrl+U no aparece ubicación ni `passwordHash`.
- El CETS sigue viendo solo nombre y tipo de sangre (#17).

---

## Tarea 3 — Envío del historial a la institución externa (HU-7.2) — [Alex]

**Estado:** hecha (D22). LnInteroperabilidad, consentimiento en miPerfil y envío con log y JSON desde la ficha del donador.

**La HU pide:** compartir el historial de donación de un donador con la institución externa, solo con el mecanismo de HU-7.1,
solo la información mínima y de donadores con consentimiento explícito, y dejar un log del intercambio.

**Hoy:**
- HU-7.3 ya está: `donadores.xhtml` muestra "Historial compartido por instituciones externas" desde `HistorialExterno`,
  separado del registro CETS y con mensaje si no hay datos. Los datos vienen del seed (institución 901 y donación externa
  del 903).
- Ya existen las tablas `InstitucionExterna`, `IntercambioExterno` (log: fechaIntercambio DATETIME, direccion
  'Enviado'/'Recibido', estatus) y `HistorialExterno`. No hay que tocar la base.
- Falta HU-7.2: nada escribe en `IntercambioExterno`.
- Hueco: `Usuario.consentimientoInteroperabilidad` y `fechaConsentimiento` existen pero ninguna pantalla los usa; el donador
  no puede dar el consentimiento.

**Decisión: opción A, envío simulado.** No hay institución real con endpoint, así que el prototipo arma el paquete mínimo,
lo deja descargable como JSON y lo registra en el log. La API REST queda como siguiente paso cuando exista un convenio.
Anotarla en TASKS.md sección 9 como D22.

**Qué hacer** (rama `feature/hu-7-2-intercambio`, regla de validadores D20 donde aplique):
- [x] Consentimiento en `miPerfil.xhtml`: segundo toggle "Autorizo compartir mi historial de donación con instituciones de
      salud participantes" ligado a `perfil.usuario.consentimientoInteroperabilidad`, apagado por defecto (opt-in, igual
      que consentimientoContacto). En `LnCuentas.guardarPerfilClinico`: `fechaConsentimiento = new Date()` al activarlo y
      `null` al apagarlo.
- [x] `LnInteroperabilidad` nuevo (no en LnDonacion, para evitar dependencias circulares) con
      `enviarHistorial(Usuario donador, InstitucionExterna institucion)`:
  - Rechaza con mensaje claro si no hay consentimiento, si la institución no está activa o si el donador no tiene donaciones.
  - Arma el paquete mínimo: identificador SIVIDO, tipo de sangre y fechas de donación. Nunca nombre, teléfono, correo ni
    ubicación.
  - Guarda en `IntercambioExterno`: institución, donador, fechaIntercambio = ahora, direccion = 'Enviado',
    estatus = 'Enviado'.
  - Métodos para listar instituciones activas y los intercambios de un donador.
- [x] Ficha del donador (`donadores.xhtml`, CETS): `p:selectOneMenu` con instituciones activas y botón "Enviar historial".
      Debajo, tabla de intercambios del donador (fecha y hora en America/Mexico_City, institución, estatus).
- [x] Descarga del paquete como archivo JSON con `p:fileDownload` (lo arma el Ln; el controller solo lo entrega).
- [x] Seed (`datos_prueba.sql`): `consentimientoInteroperabilidad = TRUE` y `fechaConsentimiento` para el 903; otro donador
      queda sin consentimiento para mostrar el rechazo. Revisar que `limpiar_datos_prueba.sql` borre los
      `IntercambioExterno` de prueba. Tras el SQL: Run.
- [x] Documento corto del spike HU-7.1: mecanismo elegido (archivo JSON), por qué (sin convenio ni endpoint real) y
      siguiente paso (API REST).
- [x] Casilla de pruebas en TASKS.md sección 8 y secuencia pendiente del .vpp.

**Terminado cuando:**
- Sin consentimiento no se envía y se explica por qué; no queda renglón en el log.
- Con consentimiento queda un renglón en `IntercambioExterno` con fecha y hora, institución y donador, y aparece en la
  tabla de la ficha.
- El JSON solo trae identificador, tipo de sangre y fechas de donación (revisarlo abriéndolo).
- El donador puede activar y desactivar el consentimiento en miPerfil y se guarda la fecha.
- HU-7.3 sigue igual.

---

## Tarea 4 — Enlace a la publicación en la notificación (HU-3.1) — [Diego]

**La HU pide:** la notificación incluye tipo de sangre, hospital y un enlace a la publicación.

**Estado:** hecha en `feature/hu-enlace-notificacion`: botón "Ver publicación" en cada tarjeta con `uuidPublico`.

**Hoy:** `notificaciones.xhtml` muestra tipo de sangre y hospital; no vi el enlace. Revisar también `confirmarInteres.xhtml`
por si ya está ahí.

- [x] En cada tarjeta de `notificaciones.xhtml`, un `p:button` "Ver publicación" con `outcome` a
      `/vista/publico/publicacion` y `f:param name="uuid" value="#{n.solicitudReposicionid.uuidPublico}"`.
- [x] No usar el id de la solicitud, siempre el UUID (D5).

**Terminado cuando:** el botón abre la ficha pública de esa solicitud; las solicitudes que ya no están Activas siguen
fuera de la lista (#25).

---

## Tarea 5 — HU nuevas para el PDF (documento)

Funcionalidades sin HU hoy: constancia de donación, marcar exclusión permanente. (Imprimir ficha y la bitácora entran en
HU-2.2 y HU-6.4.) Borradores en el formato del PDF; las iteraciones y puntos son propuestas para que el equipo las ajuste:

**HU-5.5 — Descargar constancia de donación** · Usuario: Donador · Prioridad: Media · Puntos: 3
- Descripción: Quiero descargar una constancia de cada donación registrada a mi nombre, para contar con un comprobante.
- Criterios: la constancia muestra identificador, fecha, donador, solicitud vinculada (o donación voluntaria general) y la
  próxima fecha elegible, con la leyenda de que es informativa; solo el dueño de la donación puede verla; se puede imprimir o
  guardar como PDF.

**HU-6.5 — Marcar exclusión permanente de un donador** · Usuario: Personal del CETS · Prioridad: Media · Puntos: 5
- Descripción: Quiero marcar a un donador con exclusión permanente indicando el motivo, para que el sistema le impida donar.
- Criterios: solo personal CETS con sesión institucional; el motivo es obligatorio (máximo 200 caracteres) y queda
  registrado con fecha y personal que lo marcó; el donador ve el aviso con el motivo en su perfil; no se puede registrar
  donaciones nuevas a un donador excluido; la acción no se revierte desde la aplicación.

- [ ] Agregar las dos HU a la lista maestra del PDF y a las secciones de la épica 5 y 6 (y al cronograma si aplica).
- [ ] Mantener la numeración en `TASKS.md` y quitar la nota "Funcionalidades sin HU" cuando queden registradas.

---

## Tarea 6 — Ajustes de redacción del PDF (documento)

**Estado:** hecha en el Google Doc (2026-11-27). Textos nuevos:
- HU-6.4, descripción: "(de activa a atendida, cerrada o cancelada)".
- HU-2.3, criterio: "(Activa, Atendida, Cerrada, Cancelada)".
- HU-1.2, criterio: "El sistema redirige al usuario a su panel de usuario. El personal del CETS tiene su propio inicio de sesión institucional (HU-6.1), que lo lleva a su panel administrativo."
- HU-3.3, criterio: "Al confirmar interés, el estatus de la solicitud no cambia; el panel del CETS muestra al donador en el contador y en la lista de interesados de la solicitud."
- HU-6.3, criterio: "...se muestra la cantidad de donadores que confirmaron interés y la lista con su nombre y tipo de sangre."

- [x] **HU-6.4:** la descripción dice "(activa, atendida, cerrada)". El sistema permite Atendida, Cerrada y Cancelada, y
      nunca regresar a Activa. Alinear la redacción con la regla actual.
- [x] **HU-2.3:** su criterio lista "Activa, Atendida, Cancelada". Incluir también Cerrada para que coincida con HU-6.4 y la BD.
- [x] **HU-1.2:** el criterio dice que el sistema redirige a personal del CETS a su panel desde el mismo login. Hoy el CETS usa
      un login institucional aparte (coherente con HU-6.1). Redactar el criterio como "el personal del CETS accede por el
      login institucional y es redirigido a su panel administrativo".
- [x] **HU-3.3:** aclarar que el estatus de la solicitud no cambia al confirmar interés; el CETS lo ve reflejado en el contador
      de interesados.
- [x] **HU-6.3:** el criterio habla de la cantidad; la lista con nombre y tipo de sangre (#17) coincide con la descripción
      ("ver qué donadores han confirmado interés"). Agregarlo al criterio.

---

## Orden sugerido

1 → 4 → 5/6 (rápidos) → 2 (la más larga) → 3 (según A o B). Después de cada tarea: Clean and Build, Run, casillas de la
sección 8 de `TASKS.md`, y abrir el PR. Al terminar, volver a comparar contra el PDF.
