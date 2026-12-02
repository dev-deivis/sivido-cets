-- =====================================================================
-- SIVIDO — limpiar_datos_prueba.sql
-- Borra SOLO los datos de prueba que carga sql/datos_prueba.sql
-- y lo que se haya generado en la app usando esas cuentas de prueba.
--
-- Datos de prueba: todo lo que tenga id entre 901 y 999 (rango reservado; datos_prueba.sql
-- sube el AUTO_INCREMENT a 1000, así que la app nunca crea registros en ese rango).
--   Usuario / PersonalCETS / PerfilClinico   901..999
--   SolicitudReposicion  901..999 + las que hayan creado los usuarios 901..999 desde la app
--   Hospital             901..999 (solo si ninguna solicitud real los usa)
--   CriterioExclusion    901..999
--   InstitucionExterna   901..999
-- No toca ningún otro registro. Las referencias de datos reales hacia datos
-- de prueba que admiten NULL se ponen en NULL en vez de borrarse.
--
-- No usa EXIT: se puede correr en el editor SQL de NetBeans. Después: Run (caché de EclipseLink).
-- =====================================================================

USE sivido;

-- 1) Respuestas de cuestionarios de usuarios/solicitudes de prueba
DELETE FROM RespuestaCriterio
 WHERE CuestionarioRespuestaid IN (
         SELECT id FROM CuestionarioRespuesta
          WHERE Usuarioid BETWEEN 901 AND 999
             OR SolicitudReposicionid IN (SELECT id FROM SolicitudReposicion
                                           WHERE id BETWEEN 901 AND 999 OR Usuarioid BETWEEN 901 AND 999))
    OR CriterioExclusionid BETWEEN 901 AND 999;

DELETE FROM CuestionarioRespuesta
 WHERE Usuarioid BETWEEN 901 AND 999
    OR SolicitudReposicionid IN (SELECT id FROM SolicitudReposicion
                                  WHERE id BETWEEN 901 AND 999 OR Usuarioid BETWEEN 901 AND 999);

-- 2) Intereses y notificaciones
DELETE FROM Interes
 WHERE Usuarioid BETWEEN 901 AND 999
    OR SolicitudReposicionid IN (SELECT id FROM SolicitudReposicion
                                  WHERE id BETWEEN 901 AND 999 OR Usuarioid BETWEEN 901 AND 999);

DELETE FROM Notificacion
 WHERE Usuarioid BETWEEN 901 AND 999
    OR SolicitudReposicionid IN (SELECT id FROM SolicitudReposicion
                                  WHERE id BETWEEN 901 AND 999 OR Usuarioid BETWEEN 901 AND 999);

-- 3) Bitácora de estatus
DELETE FROM HistorialEstatusSolicitud
 WHERE PersonalCETSUsuarioid BETWEEN 901 AND 999
    OR SolicitudReposicionid IN (SELECT id FROM SolicitudReposicion
                                  WHERE id BETWEEN 901 AND 999 OR Usuarioid BETWEEN 901 AND 999);

-- 4) Unidades de sangre y donaciones
DELETE FROM UnidadSangre
 WHERE PersonalCETSUsuarioid BETWEEN 901 AND 999
    OR RegistroDonacionid IN (SELECT id FROM RegistroDonacion
                               WHERE Usuarioid BETWEEN 901 AND 999 OR PersonalCETSUsuarioid BETWEEN 901 AND 999)
    OR SolicitudReposicionid IN (SELECT id FROM SolicitudReposicion
                                  WHERE id BETWEEN 901 AND 999 OR Usuarioid BETWEEN 901 AND 999);

-- Donaciones reales ligadas a una solicitud de prueba: solo se desliga (columna nullable)
UPDATE RegistroDonacion SET SolicitudReposicionid = NULL
 WHERE Usuarioid NOT BETWEEN 901 AND 999 AND PersonalCETSUsuarioid NOT BETWEEN 901 AND 999
   AND SolicitudReposicionid IN (SELECT id FROM SolicitudReposicion
                                  WHERE id BETWEEN 901 AND 999 OR Usuarioid BETWEEN 901 AND 999);

DELETE FROM RegistroDonacion
 WHERE Usuarioid BETWEEN 901 AND 999 OR PersonalCETSUsuarioid BETWEEN 901 AND 999;

-- 5) Historial clínico (registros reales que usan un criterio de prueba: solo se desligan)
UPDATE HistorialClinico SET CriterioExclusionid = NULL
 WHERE CriterioExclusionid BETWEEN 901 AND 999
   AND Usuarioid NOT BETWEEN 901 AND 999 AND PersonalCETSUsuarioid NOT BETWEEN 901 AND 999;

DELETE FROM HistorialClinico
 WHERE Usuarioid BETWEEN 901 AND 999 OR PersonalCETSUsuarioid BETWEEN 901 AND 999;

-- 6) Interoperabilidad
-- IntercambioExterno (log de HU-7.2): se borran los de los usuarios de prueba y los de las instituciones de prueba
DELETE FROM HistorialExterno   WHERE Usuarioid BETWEEN 901 AND 999 OR InstitucionExternaid BETWEEN 901 AND 999;
DELETE FROM IntercambioExterno WHERE Usuarioid BETWEEN 901 AND 999 OR InstitucionExternaid BETWEEN 901 AND 999;
DELETE FROM InstitucionExterna WHERE id BETWEEN 901 AND 999;

-- 7) Solicitudes (las reales atendidas por el personal de prueba solo se desligan)
UPDATE SolicitudReposicion SET PersonalCETSUsuarioid = NULL
 WHERE PersonalCETSUsuarioid BETWEEN 901 AND 999
   AND id NOT BETWEEN 901 AND 999 AND Usuarioid NOT BETWEEN 901 AND 999;

DELETE FROM SolicitudReposicion
 WHERE id BETWEEN 901 AND 999 OR Usuarioid BETWEEN 901 AND 999;

-- 8) Catálogos de prueba
DELETE FROM CriterioExclusion WHERE id BETWEEN 901 AND 999;

DELETE FROM Hospital
 WHERE id BETWEEN 901 AND 999
   AND id NOT IN (SELECT Hospitalid FROM SolicitudReposicion);

-- 9) Cuentas de prueba
DELETE FROM PerfilClinico WHERE Usuarioid BETWEEN 901 AND 999;
DELETE FROM PersonalCETS  WHERE Usuarioid BETWEEN 901 AND 999;
DELETE FROM Usuario       WHERE id BETWEEN 901 AND 999;
