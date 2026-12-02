-- =====================================================================
-- SIVIDO — datos_prueba.sql
-- Datos de prueba por módulo (TASKS.md, sección 2) para una base `sivido`
-- que YA tiene las 17 tablas. No crea ni borra tablas.
--
-- * Todos los registros usan IDs fijos 901–999 para no chocar con datos reales.
--   901–904 son los originales (los usan TASKS.md y las pruebas); 905+ son los de la demo.
-- * Al final se sube el AUTO_INCREMENT a 1000: lo que se cree desde la app nunca cae en 901–999.
-- * Los hospitales solo se insertan si no existe ya uno con el mismo nombre;
--   las solicitudes buscan el hospital por nombre.
-- * Para volver a cargarlo: primero corre sql/limpiar_datos_prueba.sql. Después: Run (caché de EclipseLink).
-- * No usa EXIT: se puede correr en el editor SQL de NetBeans.
--
-- Cuentas (SHA-256 sin sal, igual que LnCuentas.hash()). CETS: Cets2026!  ·  Las demás: Donador2026!
--
--   id  Cuenta                          Qué demuestra
--   --- ------------------------------- ---------------------------------------------------------------
--   901 admin@cets.oaxaca.gob.mx        CETS Administrador (login institucional)
--   905 rmartinez@cets.oaxaca.gob.mx    CETS Personal activo: registra donaciones, cambia estatus, HU-7.2
--   906 jsantiago@cets.oaxaca.gob.mx    CETS inactivo: rechazo del login (HU-6.1)
--   902 familiar@prueba.mx              Familiar original: solicitudes 901 (O−), 902 (A+), 903 (A+, Atendida)
--   907 familiar2@prueba.mx             Familiar con 6 solicitudes (Activas, Atendida, Cancelada); interesados con contacto
--   908 familiar3@prueba.mx             Familiar con 6 solicitudes; en la 908 un interesado con contacto y otro sin él
--   903 donador1@prueba.mx       O−     Cercano al Civil, elegible, con interoperabilidad (HU-7.2) e historial externo
--   904 donador2@prueba.mx       A+     Lejano (Istmo), exclusión permanente, dentro de los 56 días
--   909 donador3@prueba.mx       A+     Elegible, contacto e interoperabilidad; donación ligada a la 914 (Atendida)
--   910 donador4@prueba.mx       A−     Dentro de los 56 días: tiene avisos pero no puede confirmar interés
--   911 donador5@prueba.mx       B+     Dueño de la solicitud 907 (B+): no recibe su aviso
--   912 donador6@prueba.mx       B−     Elegible, SIN consentimiento de contacto, con interoperabilidad
--   913 donador7@prueba.mx       AB+    Elegible, nunca ha donado, con contacto
--   914 donador8@prueba.mx       AB−    Tlacolula (~25 km): fuera de radio, sin avisos
--   915 donador9@prueba.mx       O+     Elegible, contacto e interoperabilidad, historial externo e intercambio enviado
--   916 donador10@prueba.mx      O−     Radio 10: muchos avisos; donó hace 10 días (no elegible), 2 donaciones
--   917 donador11@prueba.mx      O+     Etla (~17 km): fuera de radio, sin avisos
--   918 donador12@prueba.mx      —      Sin PerfilClinico: tiene que completarlo antes de confirmar interés
-- =====================================================================

-- Hora de México (UTC-6 fijo desde 2022, sin horario de verano): los NOW() de este seed coinciden con la hora
-- que muestran las vistas (TASKS.md #45).
SET time_zone = '-06:00';

USE sivido;

START TRANSACTION;

-- ---------------------------------------------------------------------
-- 2.1 Comunes
-- ---------------------------------------------------------------------

-- Catálogo de hospitales (HU-2.1). Coordenadas aproximadas de la ciudad de Oaxaca.
INSERT INTO Hospital (id, nombre, latitud, longitud)
SELECT 901, 'Hospital General "Dr. Aurelio Valdivieso" (Hospital Civil)', 17.070200, -96.718700 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM Hospital WHERE nombre = 'Hospital General "Dr. Aurelio Valdivieso" (Hospital Civil)');
INSERT INTO Hospital (id, nombre, latitud, longitud)
SELECT 902, 'Hospital Regional de Alta Especialidad de Oaxaca (HRAEO)', 16.963700, -96.712000 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM Hospital WHERE nombre = 'Hospital Regional de Alta Especialidad de Oaxaca (HRAEO)');
INSERT INTO Hospital (id, nombre, latitud, longitud)
SELECT 903, 'Hospital General de Zona No. 1 IMSS Oaxaca', 17.079000, -96.709000 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM Hospital WHERE nombre = 'Hospital General de Zona No. 1 IMSS Oaxaca');
INSERT INTO Hospital (id, nombre, latitud, longitud)
SELECT 904, 'Hospital Regional Presidente Juárez ISSSTE', 17.080700, -96.710600 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM Hospital WHERE nombre = 'Hospital Regional Presidente Juárez ISSSTE');
INSERT INTO Hospital (id, nombre, latitud, longitud)
SELECT 905, 'Hospital de la Niñez Oaxaqueña', 16.970000, -96.718000 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM Hospital WHERE nombre = 'Hospital de la Niñez Oaxaqueña');

-- Personal CETS (HU-6.x, HU-5.1). Login institucional con Cets2026!
--   901 Administrador activo, 905 Personal activo, 906 Personal INACTIVO (HU-6.1: el login lo rechaza).
INSERT INTO Usuario (id, nombreCompleto, telefono, correo, passwordHash, fechaRegistro) VALUES
 (901, 'Administrador CETS Prueba', '9510000001', 'personal.cets@prueba.mx',
  'b4eb84f0c1d0ee7d6a1cd590e626a405a50e2a005dc68683543bc93762cd8525', CURDATE()),
 (905, 'Rosa Elena Martínez Cruz',  '9510000905', 'rosa.martinez@prueba.mx',
  'b4eb84f0c1d0ee7d6a1cd590e626a405a50e2a005dc68683543bc93762cd8525', CURDATE() - INTERVAL 300 DAY),
 (906, 'Jorge Luis Santiago Pérez', '9510000906', 'jorge.santiago@prueba.mx',
  'b4eb84f0c1d0ee7d6a1cd590e626a405a50e2a005dc68683543bc93762cd8525', CURDATE() - INTERVAL 400 DAY);
INSERT INTO PersonalCETS (Usuarioid, rol, correoInstitucional, activo) VALUES
 (901, 'Administrador', 'admin@cets.oaxaca.gob.mx',     TRUE),
 (905, 'Personal',      'rmartinez@cets.oaxaca.gob.mx', TRUE),
 (906, 'Personal',      'jsantiago@cets.oaxaca.gob.mx', FALSE);

-- Familiares y donadores (password: Donador2026!)
INSERT INTO Usuario (id, nombreCompleto, telefono, correo, passwordHash, fechaRegistro) VALUES
 (902, 'Familiar Prueba',    '9510000002', 'familiar@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE()),
 (903, 'Donador Cercano O-', '9510000003', 'donador1@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE()),
 (904, 'Donador Lejano A+',  '9510000004', 'donador2@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE()),
 (907, 'Laura Hernández Vásquez',      '9510000907', 'familiar2@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE() - INTERVAL 130 DAY),
 (908, 'Miguel Ángel Ramírez López',   '9510000908', 'familiar3@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE() - INTERVAL 70 DAY),
 (909, 'Ana Sofía García Morales',     '9510000909', 'donador3@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE() - INTERVAL 600 DAY),
 (910, 'Carlos Eduardo Jiménez Reyes', '9510000910', 'donador4@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE() - INTERVAL 90 DAY),
 (911, 'Fernanda López Mendoza',       '9510000911', 'donador5@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE() - INTERVAL 45 DAY),
 (912, 'Ricardo Torres Aguilar',       '9510000912', 'donador6@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE() - INTERVAL 500 DAY),
 (913, 'Gabriela Cruz Velasco',        '9510000913', 'donador7@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE() - INTERVAL 30 DAY),
 (914, 'José Antonio Ruiz Matías',     '9510000914', 'donador8@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE() - INTERVAL 60 DAY),
 (915, 'Daniela Pérez Castillo',       '9510000915', 'donador9@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE() - INTERVAL 700 DAY),
 (916, 'Luis Fernando Vásquez Ortiz',  '9510000916', 'donador10@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE() - INTERVAL 365 DAY),
 (917, 'Patricia Gómez Sánchez',       '9510000917', 'donador11@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE() - INTERVAL 20 DAY),
 (918, 'Andrés Martínez Bautista',     '9510000918', 'donador12@prueba.mx',
  '555d0ba5699947a8381c09a09a0c93e591e12623ccbf5ba7ff6e89f74528b5d4', CURDATE() - INTERVAL 2 DAY);

-- Perfiles clínicos (PK compartida con Usuario). 903 está a ~1 km del Hospital Civil; 904 está en el Istmo.
-- Los 8 grupos sanguíneos; 914 (Tlacolula) y 917 (Etla) quedan fuera del radio de todos los hospitales.
-- 918 no tiene perfil a propósito.
INSERT INTO PerfilClinico (Usuarioid, tipoSanguineo, factorRh, fechaRegistroPerfil, radioNotificacion, latitud, longitud) VALUES
 (903, 'O',  '-', CURDATE(),                     5,  17.065000, -96.720000),
 (904, 'A',  '+', CURDATE(),                     3,  16.200000, -95.200000),
 (909, 'A',  '+', CURDATE() - INTERVAL 600 DAY,  5,  17.075000, -96.723000),   -- centro, junto al Civil
 (910, 'A',  '-', CURDATE() - INTERVAL 90 DAY,   3,  17.083000, -96.706000),   -- junto al IMSS
 (911, 'B',  '+', CURDATE() - INTERVAL 45 DAY,   10, 17.061000, -96.726000),   -- centro
 (912, 'B',  '-', CURDATE() - INTERVAL 500 DAY,  5,  16.976000, -96.721000),   -- sur, junto a Niñez
 (913, 'AB', '+', CURDATE() - INTERVAL 30 DAY,   3,  16.959000, -96.709000),   -- junto al HRAEO
 (914, 'AB', '-', CURDATE() - INTERVAL 60 DAY,   10, 16.955000, -96.475000),   -- Tlacolula
 (915, 'O',  '+', CURDATE() - INTERVAL 700 DAY,  5,  17.086000, -96.713000),   -- junto al ISSSTE
 (916, 'O',  '-', CURDATE() - INTERVAL 365 DAY,  10, 17.050000, -96.715000),   -- centro-sur
 (917, 'O',  '+', CURDATE() - INTERVAL 20 DAY,   5,  17.200000, -96.800000);   -- Etla

-- Consentimientos. Contacto (HU-1.4): 909, 911, 913, 915, 916, 917 sí; 910, 912, 914 no.
-- Interoperabilidad (HU-7.2): 903, 909, 912 y 915 sí (con fecha); 904 y los demás no, para mostrar el rechazo.
UPDATE Usuario SET consentimientoContacto = TRUE WHERE id IN (909, 911, 913, 915, 916, 917);
UPDATE Usuario SET consentimientoInteroperabilidad = TRUE, fechaConsentimiento = NOW()                    WHERE id = 903;
UPDATE Usuario SET consentimientoInteroperabilidad = TRUE, fechaConsentimiento = NOW() - INTERVAL 200 DAY WHERE id = 909;
UPDATE Usuario SET consentimientoInteroperabilidad = TRUE, fechaConsentimiento = NOW() - INTERVAL 150 DAY WHERE id = 912;
UPDATE Usuario SET consentimientoInteroperabilidad = TRUE, fechaConsentimiento = NOW() - INTERVAL 30 DAY  WHERE id = 915;

-- ---------------------------------------------------------------------
-- 2.2 Solicitudes
-- ---------------------------------------------------------------------
-- 11 Activas (901, 902, 905–913) para ver el paginador de solicitudesActivas (rows=10).
-- Las no Activas llevan PersonalCETSUsuarioid y su renglón de bitácora (como LnPanelCETS.cambiarEstatus).
INSERT INTO SolicitudReposicion
 (id, folioCETS, tipoSanguineo, factorRh, descripcion, estatus, fechaHoraRegistro, uuidPublico, Usuarioid,
  PersonalCETSUsuarioid, Hospitalid) VALUES
 (901, 'CETS-OAX-2026-0901', 'O', '-', 'Cirugía programada, se requieren 3 donadores', 'Activa',
  NOW(), UUID(), 902, NULL,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital General "Dr. Aurelio Valdivieso" (Hospital Civil)')),
 (902, 'CETS-OAX-2026-0902', 'A', '+', 'Accidente vial', 'Activa',
  NOW() - INTERVAL 1 DAY, UUID(), 902, NULL,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital Regional de Alta Especialidad de Oaxaca (HRAEO)')),
 -- 903: A+ para que la donación 902 (904, A+) sea compatible; registrada antes de esa donación (hace 20 días)
 (903, 'CETS-OAX-2026-0903', 'A', '+', 'Solicitud ya atendida', 'Atendida',
  NOW() - INTERVAL 22 DAY, UUID(), 902, 901,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital General de Zona No. 1 IMSS Oaxaca')),
 (905, 'CETS-OAX-2026-0905', 'O', '+', 'Cirugía de cadera, se requieren 2 donadores', 'Activa',
  NOW() - INTERVAL 2 HOUR, UUID(), 907, NULL,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital General "Dr. Aurelio Valdivieso" (Hospital Civil)')),
 (906, 'CETS-OAX-2026-0906', 'A', '+', 'Paciente en quimioterapia con anemia', 'Activa',
  NOW() - INTERVAL 1 DAY, UUID(), 907, NULL,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital General de Zona No. 1 IMSS Oaxaca')),
 (907, 'CETS-OAX-2026-0907', 'B', '+', 'Reposición por transfusión en urgencias', 'Activa',
  NOW() - INTERVAL 2 DAY, UUID(), 911, NULL,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital Regional Presidente Juárez ISSSTE')),
 (908, 'CETS-OAX-2026-0908', 'AB', '+', 'Cirugía cardiaca programada', 'Activa',
  NOW() - INTERVAL 3 DAY, UUID(), 908, NULL,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital Regional de Alta Especialidad de Oaxaca (HRAEO)')),
 (909, 'CETS-OAX-2026-0909', 'A', '-', 'Niña con leucemia en tratamiento', 'Activa',
  NOW() - INTERVAL 4 DAY, UUID(), 908, NULL,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital de la Niñez Oaxaqueña')),
 (910, 'CETS-OAX-2026-0910', 'O', '-', 'Hemorragia posparto', 'Activa',
  NOW() - INTERVAL 5 DAY, UUID(), 907, NULL,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital General "Dr. Aurelio Valdivieso" (Hospital Civil)')),
 (911, 'CETS-OAX-2026-0911', 'B', '-', 'Recién nacido prematuro', 'Activa',
  NOW() - INTERVAL 6 DAY, UUID(), 907, NULL,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital de la Niñez Oaxaqueña')),
 (912, 'CETS-OAX-2026-0912', 'AB', '-', 'Trasplante renal programado', 'Activa',
  NOW() - INTERVAL 8 DAY, UUID(), 908, NULL,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital General de Zona No. 1 IMSS Oaxaca')),
 (913, 'CETS-OAX-2026-0913', 'O', '+', 'Quemaduras de segundo grado', 'Activa',
  NOW() - INTERVAL 10 DAY, UUID(), 908, NULL,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital Regional de Alta Especialidad de Oaxaca (HRAEO)')),
 (914, 'CETS-OAX-2026-0914', 'A', '+', 'Cirugía de vesícula', 'Atendida',
  NOW() - INTERVAL 122 DAY, UUID(), 907, 901,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital General "Dr. Aurelio Valdivieso" (Hospital Civil)')),
 (915, 'CETS-OAX-2026-0915', 'O', '-', 'Fractura expuesta por accidente', 'Atendida',
  NOW() - INTERVAL 12 DAY, UUID(), 908, 905,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital Regional Presidente Juárez ISSSTE')),
 (916, 'CETS-OAX-2026-0916', 'B', '+', 'Cirugía de rodilla ya realizada', 'Cerrada',
  NOW() - INTERVAL 60 DAY, UUID(), 908, 901,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital General de Zona No. 1 IMSS Oaxaca')),
 (917, 'CETS-OAX-2026-0917', 'AB', '+', 'Cirugía reprogramada por el hospital', 'Cancelada',
  NOW() - INTERVAL 20 DAY, UUID(), 907, 905,
  (SELECT id FROM Hospital WHERE nombre = 'Hospital de la Niñez Oaxaqueña'));

-- Bitácora de estatus (HU-6.4) de las solicitudes no Activas
INSERT INTO HistorialEstatusSolicitud
 (id, SolicitudReposicionid, PersonalCETSUsuarioid, estatusAnterior, estatusNuevo, fechaCambio) VALUES
 (901, 903, 901, 'Activa', 'Atendida',  NOW() - INTERVAL 20 DAY),
 (905, 914, 901, 'Activa', 'Atendida',  NOW() - INTERVAL 120 DAY),
 (906, 915, 905, 'Activa', 'Atendida',  NOW() - INTERVAL 10 DAY),
 (907, 916, 901, 'Activa', 'Cerrada',   NOW() - INTERVAL 45 DAY),
 (908, 917, 905, 'Activa', 'Cancelada', NOW() - INTERVAL 18 DAY);

-- ---------------------------------------------------------------------
-- 2.3 Notificaciones y cuestionario
-- ---------------------------------------------------------------------
INSERT INTO CriterioExclusion (id, criterio, tipoRespuesta, activo, tipoExclusion, duracionDias) VALUES
 (901, '¿Te hiciste un tatuaje o perforación en los últimos 12 meses?',    'SiNo', TRUE,  'Temporal',   365),
 (902, '¿Has tenido hepatitis B o C?',                                     'SiNo', TRUE,  'Permanente', NULL),
 (903, '¿Tomaste antibióticos en los últimos 7 días?',                     'SiNo', TRUE,  'Temporal',   7),
 (904, '¿Pesas menos de 50 kg?',                                           'SiNo', FALSE, 'Temporal',   0),
 (905, '¿Recibiste una transfusión de sangre en los últimos 12 meses?',    'SiNo', TRUE,  'Temporal',   365),
 (906, '¿Tuviste fiebre o alguna infección en los últimos 14 días?',       'SiNo', TRUE,  'Temporal',   14),
 (907, '¿Has tenido un resultado reactivo a VIH?',                         'SiNo', TRUE,  'Permanente', NULL);

-- Avisos (HU-3.1/3.2): solo donadores compatibles (LnCuentas.RECEPTORES) dentro de su radio y nunca al dueño.
-- distanciaAproximada = haversine donador-hospital redondeada hacia arriba a 0.5 km (LnNotificacion).
INSERT INTO Notificacion (id, distanciaAproximada, estatus, fechaEnvio, Usuarioid, SolicitudReposicionid) VALUES
 (901, 1.00,  'Enviada', NOW(),                                          903, 901),
 (905, 2.00,  'Enviada', NOW() - INTERVAL 2 HOUR + INTERVAL 1 MINUTE,    915, 905),
 (906, 2.50,  'Enviada', NOW() - INTERVAL 2 HOUR + INTERVAL 1 MINUTE,    916, 905),
 (907, 2.00,  'Enviada', NOW() - INTERVAL 1 DAY + INTERVAL 1 MINUTE,     909, 906),
 (908, 1.00,  'Enviada', NOW() - INTERVAL 1 DAY + INTERVAL 1 MINUTE,     910, 906),
 (909, 1.00,  'Enviada', NOW() - INTERVAL 1 DAY + INTERVAL 1 MINUTE,     915, 906),
 (910, 3.50,  'Enviada', NOW() - INTERVAL 1 DAY + INTERVAL 1 MINUTE,     916, 906),
 (911, 1.00,  'Enviada', NOW() - INTERVAL 2 DAY + INTERVAL 1 MINUTE,     915, 907),
 (912, 3.50,  'Enviada', NOW() - INTERVAL 2 DAY + INTERVAL 1 MINUTE,     916, 907),
 (913, 2.00,  'Enviada', NOW() - INTERVAL 3 DAY + INTERVAL 1 MINUTE,     912, 908),
 (914, 1.00,  'Enviada', NOW() - INTERVAL 3 DAY + INTERVAL 1 MINUTE,     913, 908),
 (915, 10.00, 'Enviada', NOW() - INTERVAL 3 DAY + INTERVAL 1 MINUTE,     916, 908),
 (916, 9.00,  'Enviada', NOW() - INTERVAL 4 DAY + INTERVAL 1 MINUTE,     916, 909),
 (917, 2.50,  'Enviada', NOW() - INTERVAL 5 DAY + INTERVAL 1 MINUTE,     916, 910),
 (918, 1.00,  'Enviada', NOW() - INTERVAL 6 DAY + INTERVAL 1 MINUTE,     912, 911),
 (919, 9.00,  'Enviada', NOW() - INTERVAL 6 DAY + INTERVAL 1 MINUTE,     916, 911),
 (920, 1.00,  'Enviada', NOW() - INTERVAL 8 DAY + INTERVAL 1 MINUTE,     910, 912),
 (921, 3.50,  'Enviada', NOW() - INTERVAL 8 DAY + INTERVAL 1 MINUTE,     916, 912),
 (922, 10.00, 'Enviada', NOW() - INTERVAL 10 DAY + INTERVAL 1 MINUTE,    916, 913),
 (923, 1.00,  'Enviada', NOW() - INTERVAL 122 DAY + INTERVAL 1 MINUTE,   909, 914),
 (924, 3.50,  'Enviada', NOW() - INTERVAL 12 DAY + INTERVAL 1 MINUTE,    916, 915);

-- Interés confirmado (HU-3.3): donadores elegibles y compatibles, con y sin consentimiento de contacto.
-- 909→914 y 916→915 son anteriores a su donación ligada.
INSERT INTO Interes (Usuarioid, SolicitudReposicionid, fechaInteres) VALUES
 (915, 905, NOW() - INTERVAL 1 HOUR),     -- con contacto (familiar2)
 (909, 906, NOW() - INTERVAL 20 HOUR),    -- con contacto (familiar2)
 (912, 908, NOW() - INTERVAL 2 DAY),      -- sin contacto (familiar3)
 (913, 908, NOW() - INTERVAL 50 HOUR),    -- con contacto (familiar3)
 (912, 911, NOW() - INTERVAL 5 DAY),      -- sin contacto (familiar2)
 (909, 914, NOW() - INTERVAL 121 DAY),
 (916, 915, NOW() - INTERVAL 11 DAY);

-- ---------------------------------------------------------------------
-- 2.4 Donaciones e historial
-- ---------------------------------------------------------------------
-- proximaFechaElegible = fechaDonacion + 56 días; ningún donador tiene dos donaciones a menos de 56 días.
-- 903: hace 200 días → elegible.  904: hace 20 días, ligada a la 903 (A+) → todavía no.
-- 909: ligada a la 914 (A+).  916: general hace 200 y ligada a la 915 (O−) hace 10 → no elegible.
-- 910: hace 30 → no elegible.  912 y 915: generales, ya elegibles.
INSERT INTO RegistroDonacion (id, fechaDonacion, proximaFechaElegible, Usuarioid, PersonalCETSUsuarioid, SolicitudReposicionid) VALUES
 (901, CURDATE() - INTERVAL 200 DAY, CURDATE() - INTERVAL 144 DAY, 903, 901, NULL),
 (902, CURDATE() - INTERVAL 20 DAY,  CURDATE() + INTERVAL 36 DAY,  904, 901, 903),
 (905, CURDATE() - INTERVAL 120 DAY, CURDATE() - INTERVAL 64 DAY,  909, 901, 914),
 (906, CURDATE() - INTERVAL 200 DAY, CURDATE() - INTERVAL 144 DAY, 916, 901, NULL),
 (907, CURDATE() - INTERVAL 10 DAY,  CURDATE() + INTERVAL 46 DAY,  916, 905, 915),
 (908, CURDATE() - INTERVAL 30 DAY,  CURDATE() + INTERVAL 26 DAY,  910, 905, NULL),
 (909, CURDATE() - INTERVAL 90 DAY,  CURDATE() - INTERVAL 34 DAY,  912, 901, NULL),
 (910, CURDATE() - INTERVAL 70 DAY,  CURDATE() - INTERVAL 14 DAY,  915, 905, NULL);

-- 904 tiene un padecimiento con exclusión permanente (criterio 902), detectado DESPUÉS de su donación de hace 20 días.
INSERT INTO HistorialClinico (id, diagnostico, fechaDeteccion, observaciones, Usuarioid, PersonalCETSUsuarioid, CriterioExclusionid) VALUES
 (901, 'Hepatitis C', CURDATE() - INTERVAL 10 DAY, 'Detectada en el tamizaje de su última donación', 904, 901, 902);
-- D10: la fuente única es Usuario.exclusionPermanente.
UPDATE Usuario SET exclusionPermanente = TRUE WHERE id = 904;

-- Historial externo (HU-7.3)
-- 901 activa (aparece en el combo de HU-7.2); 902 inactiva (no aparece: el Ln también la rechaza)
INSERT INTO InstitucionExterna (id, nombreInstitucion, tipoConexion, contactoTecnico, activa) VALUES
 (901, 'Banco de Sangre externo (prueba)', 'API REST', 'soporte@prueba.mx', TRUE),
 (902, 'Hospital externo inactivo (prueba)', 'Archivo JSON', 'soporte@prueba.mx', FALSE);
INSERT INTO HistorialExterno (id, Usuarioid, InstitucionExternaid, fechaDonacion, observaciones) VALUES
 (901, 903, 901, '2025-03-10', 'Donación registrada en otra institución'),
 (905, 915, 901, CURDATE() - INTERVAL 400 DAY, 'Donación de sangre total'),
 (906, 912, 901, CURDATE() - INTERVAL 300 DAY, 'Donación de sangre total'),
 (907, 909, 902, CURDATE() - INTERVAL 500 DAY, 'Donación registrada antes de que la institución se diera de baja');

-- Log de intercambio (HU-7.2): 915 tiene consentimiento y donaciones, y su historial ya se envió a la 901.
INSERT INTO IntercambioExterno (id, InstitucionExternaid, Usuarioid, fechaIntercambio, direccion, estatus) VALUES
 (905, 901, 915, NOW() - INTERVAL 3 DAY, 'Enviado', 'Enviado');

COMMIT;

-- Lo que se cree desde la app empieza en 1000: nunca cae en el rango de prueba 901–999.
-- (Si una tabla ya tiene ids mayores, MySQL deja el siguiente al máximo + 1.)
ALTER TABLE Usuario                   AUTO_INCREMENT = 1000;
ALTER TABLE Hospital                  AUTO_INCREMENT = 1000;
ALTER TABLE SolicitudReposicion       AUTO_INCREMENT = 1000;
ALTER TABLE HistorialEstatusSolicitud AUTO_INCREMENT = 1000;
ALTER TABLE CriterioExclusion         AUTO_INCREMENT = 1000;
ALTER TABLE Notificacion              AUTO_INCREMENT = 1000;
ALTER TABLE RegistroDonacion          AUTO_INCREMENT = 1000;
ALTER TABLE HistorialClinico          AUTO_INCREMENT = 1000;
ALTER TABLE InstitucionExterna        AUTO_INCREMENT = 1000;
ALTER TABLE HistorialExterno          AUTO_INCREMENT = 1000;
ALTER TABLE IntercambioExterno        AUTO_INCREMENT = 1000;

-- ---------------------------------------------------------------------
-- Verificación
-- ---------------------------------------------------------------------
-- 1) Filas cargadas
SELECT 'Usuario' AS tabla, COUNT(*) AS filas FROM Usuario WHERE id BETWEEN 901 AND 999                     -- 18
UNION ALL SELECT 'PersonalCETS',              COUNT(*) FROM PersonalCETS              WHERE Usuarioid BETWEEN 901 AND 999   -- 3
UNION ALL SELECT 'PerfilClinico',             COUNT(*) FROM PerfilClinico             WHERE Usuarioid BETWEEN 901 AND 999   -- 11
UNION ALL SELECT 'SolicitudReposicion',       COUNT(*) FROM SolicitudReposicion       WHERE id BETWEEN 901 AND 999          -- 16
UNION ALL SELECT 'SolicitudReposicion Activa',COUNT(*) FROM SolicitudReposicion       WHERE id BETWEEN 901 AND 999 AND estatus = 'Activa' -- 11
UNION ALL SELECT 'HistorialEstatusSolicitud', COUNT(*) FROM HistorialEstatusSolicitud WHERE id BETWEEN 901 AND 999          -- 5
UNION ALL SELECT 'CriterioExclusion',         COUNT(*) FROM CriterioExclusion         WHERE id BETWEEN 901 AND 999          -- 7
UNION ALL SELECT 'Notificacion',              COUNT(*) FROM Notificacion              WHERE id BETWEEN 901 AND 999          -- 21
UNION ALL SELECT 'Interes',                   COUNT(*) FROM Interes                   WHERE Usuarioid BETWEEN 901 AND 999   -- 7
UNION ALL SELECT 'RegistroDonacion',          COUNT(*) FROM RegistroDonacion          WHERE id BETWEEN 901 AND 999          -- 8
UNION ALL SELECT 'HistorialClinico',          COUNT(*) FROM HistorialClinico          WHERE id BETWEEN 901 AND 999          -- 1
UNION ALL SELECT 'InstitucionExterna',        COUNT(*) FROM InstitucionExterna        WHERE id BETWEEN 901 AND 999          -- 2
UNION ALL SELECT 'HistorialExterno',          COUNT(*) FROM HistorialExterno          WHERE id BETWEEN 901 AND 999          -- 4
UNION ALL SELECT 'IntercambioExterno',        COUNT(*) FROM IntercambioExterno        WHERE id BETWEEN 901 AND 999;         -- 1

-- 2) Coherencia con las reglas del código: TODAS las filas deben dar 0
WITH compat (donador, receptor) AS (   -- LnCuentas.RECEPTORES
          SELECT 'O-','O-'  UNION ALL SELECT 'O-','O+'  UNION ALL SELECT 'O-','A-'  UNION ALL SELECT 'O-','A+'
UNION ALL SELECT 'O-','B-'  UNION ALL SELECT 'O-','B+'  UNION ALL SELECT 'O-','AB-' UNION ALL SELECT 'O-','AB+'
UNION ALL SELECT 'O+','O+'  UNION ALL SELECT 'O+','A+'  UNION ALL SELECT 'O+','B+'  UNION ALL SELECT 'O+','AB+'
UNION ALL SELECT 'A-','A-'  UNION ALL SELECT 'A-','A+'  UNION ALL SELECT 'A-','AB-' UNION ALL SELECT 'A-','AB+'
UNION ALL SELECT 'A+','A+'  UNION ALL SELECT 'A+','AB+'
UNION ALL SELECT 'B-','B-'  UNION ALL SELECT 'B-','B+'  UNION ALL SELECT 'B-','AB-' UNION ALL SELECT 'B-','AB+'
UNION ALL SELECT 'B+','B+'  UNION ALL SELECT 'B+','AB+'
UNION ALL SELECT 'AB-','AB-' UNION ALL SELECT 'AB-','AB+'
UNION ALL SELECT 'AB+','AB+'),
sol AS (SELECT s.*, CONCAT(s.tipoSanguineo, s.factorRh) AS grupo FROM SolicitudReposicion s WHERE s.id BETWEEN 901 AND 999),
per AS (SELECT p.*, CONCAT(p.tipoSanguineo, p.factorRh) AS grupo FROM PerfilClinico p WHERE p.Usuarioid BETWEEN 901 AND 999)
          SELECT 'Folio Activo repetido' AS chequeo, COUNT(*) AS problemas
            FROM (SELECT folioCETS FROM SolicitudReposicion WHERE estatus = 'Activa'
                   GROUP BY folioCETS HAVING COUNT(*) > 1) x
UNION ALL SELECT 'Folio con formato inválido', COUNT(*) FROM sol WHERE folioCETS NOT REGEXP '^CETS-OAX-[0-9]{4}-[0-9]{4}$'
UNION ALL SELECT 'Teléfono que no es de 10 dígitos', COUNT(*) FROM Usuario
           WHERE id BETWEEN 901 AND 999 AND telefono NOT REGEXP '^[0-9]{10}$'
UNION ALL SELECT 'Correo con formato inválido', COUNT(*) FROM Usuario
           WHERE id BETWEEN 901 AND 999 AND correo NOT REGEXP '^[^@[:space:]]+@[^@[:space:]]+\\.[^@[:space:]]+$'
UNION ALL SELECT 'Aviso al dueño de la solicitud', COUNT(*) FROM Notificacion n JOIN sol ON sol.id = n.SolicitudReposicionid
           WHERE n.Usuarioid = sol.Usuarioid
UNION ALL SELECT 'Aviso a donador incompatible o sin perfil', COUNT(*) FROM Notificacion n
           JOIN sol ON sol.id = n.SolicitudReposicionid LEFT JOIN per ON per.Usuarioid = n.Usuarioid
           WHERE NOT EXISTS (SELECT 1 FROM compat c WHERE c.donador = per.grupo AND c.receptor = sol.grupo)
UNION ALL SELECT 'Aviso fuera del radio o con distancia mal calculada', COUNT(*) FROM Notificacion n
           JOIN sol ON sol.id = n.SolicitudReposicionid JOIN per ON per.Usuarioid = n.Usuarioid
           JOIN Hospital h ON h.id = sol.Hospitalid
           WHERE n.distanciaAproximada > per.radioNotificacion
              OR n.distanciaAproximada <> GREATEST(0.5, CEIL(ST_Distance_Sphere(POINT(per.longitud, per.latitud),
                                           POINT(h.longitud, h.latitud), 6371000) / 1000 / 0.5) * 0.5)
UNION ALL SELECT 'Aviso a donador con exclusión permanente', COUNT(*) FROM Notificacion n
           JOIN Usuario u ON u.id = n.Usuarioid WHERE n.id BETWEEN 901 AND 999 AND u.exclusionPermanente
UNION ALL SELECT 'Interés del dueño o de donador incompatible', COUNT(*) FROM Interes i
           JOIN sol ON sol.id = i.SolicitudReposicionid LEFT JOIN per ON per.Usuarioid = i.Usuarioid
           WHERE i.Usuarioid = sol.Usuarioid
              OR NOT EXISTS (SELECT 1 FROM compat c WHERE c.donador = per.grupo AND c.receptor = sol.grupo)
UNION ALL SELECT 'Interés en Activa de donador no elegible hoy', COUNT(*) FROM Interes i
           JOIN sol ON sol.id = i.SolicitudReposicionid
           WHERE sol.estatus = 'Activa'
             AND EXISTS (SELECT 1 FROM RegistroDonacion r WHERE r.Usuarioid = i.Usuarioid
                          AND r.proximaFechaElegible > CURDATE())
UNION ALL SELECT 'Donación ligada incompatible', COUNT(*) FROM RegistroDonacion r
           JOIN sol ON sol.id = r.SolicitudReposicionid LEFT JOIN per ON per.Usuarioid = r.Usuarioid
           WHERE NOT EXISTS (SELECT 1 FROM compat c WHERE c.donador = per.grupo AND c.receptor = sol.grupo)
UNION ALL SELECT 'Donación ligada anterior a su solicitud', COUNT(*) FROM RegistroDonacion r
           JOIN sol ON sol.id = r.SolicitudReposicionid WHERE r.fechaDonacion < DATE(sol.fechaHoraRegistro)
UNION ALL SELECT 'proximaFechaElegible distinta de fecha + 56', COUNT(*) FROM RegistroDonacion
           WHERE id BETWEEN 901 AND 999 AND proximaFechaElegible <> fechaDonacion + INTERVAL 56 DAY
UNION ALL SELECT 'Donaciones del mismo donador a menos de 56 días', COUNT(*) FROM RegistroDonacion a
           JOIN RegistroDonacion b ON a.Usuarioid = b.Usuarioid AND a.id < b.id
           WHERE a.Usuarioid BETWEEN 901 AND 999 AND ABS(DATEDIFF(a.fechaDonacion, b.fechaDonacion)) < 56
UNION ALL SELECT 'Donación con exclusión permanente ya detectada', COUNT(*) FROM RegistroDonacion r
           JOIN HistorialClinico hc ON hc.Usuarioid = r.Usuarioid
           JOIN CriterioExclusion ce ON ce.id = hc.CriterioExclusionid AND ce.tipoExclusion = 'Permanente'
           WHERE r.Usuarioid BETWEEN 901 AND 999 AND hc.fechaDeteccion <= r.fechaDonacion
UNION ALL SELECT 'Donación registrada por CETS inactivo', COUNT(*) FROM RegistroDonacion r
           JOIN PersonalCETS pc ON pc.Usuarioid = r.PersonalCETSUsuarioid WHERE r.id BETWEEN 901 AND 999 AND NOT pc.activo
UNION ALL SELECT 'Solicitud no Activa sin bitácora o sin personal', COUNT(*) FROM sol
           WHERE sol.estatus <> 'Activa'
             AND (sol.PersonalCETSUsuarioid IS NULL
                  OR NOT EXISTS (SELECT 1 FROM HistorialEstatusSolicitud h
                                  WHERE h.SolicitudReposicionid = sol.id AND h.estatusNuevo = sol.estatus))
UNION ALL SELECT 'Solicitud Activa con personal asignado', COUNT(*) FROM sol
           WHERE sol.estatus = 'Activa' AND sol.PersonalCETSUsuarioid IS NOT NULL
UNION ALL SELECT 'Atendida sin donación ligada', COUNT(*) FROM sol
           WHERE sol.estatus = 'Atendida'
             AND NOT EXISTS (SELECT 1 FROM RegistroDonacion r WHERE r.SolicitudReposicionid = sol.id)
UNION ALL SELECT 'Intercambio sin consentimiento o sin donaciones', COUNT(*) FROM IntercambioExterno ie
           JOIN Usuario u ON u.id = ie.Usuarioid
           WHERE ie.id BETWEEN 901 AND 999
             AND (NOT u.consentimientoInteroperabilidad
                  OR NOT EXISTS (SELECT 1 FROM RegistroDonacion r WHERE r.Usuarioid = u.id))
UNION ALL SELECT 'Texto con "PRUEBA:"', COUNT(*) FROM sol WHERE descripcion LIKE '%PRUEBA:%';
