-- ============================================================
--  QUINDIOFLIX - Modelo Físico (DDL)
--  Base de Datos: Oracle 21c
--  Descripción: Plataforma de streaming multimedia para Colombia
--  Curso: Bases de Datos II
-- ============================================================

-- ============================================================
-- TABLA: PLANES
-- Almacena los planes de suscripción disponibles en la plataforma.
-- Los tres planes son: Básico, Estándar y Premium.
-- ============================================================
CREATE TABLE PLANES (
    id_plan       NUMBER(5)       NOT NULL, -- Identificador único del plan
    nombre        VARCHAR2(50)    NOT NULL, -- Nombre del plan (Básico, Estándar, Premium)
    pantallas_max NUMBER(1)       NOT NULL, -- Número máximo de pantallas simultáneas
    calidad       VARCHAR2(10)    NOT NULL, -- Calidad de video (SD, HD, 4K)
    precio_mes    NUMBER(10,2)    NOT NULL, -- Precio mensual en pesos colombianos
    perfiles_max  NUMBER(1)       NOT NULL, -- Número máximo de perfiles por cuenta
    CONSTRAINT pk_planes          PRIMARY KEY (id_plan),
    CONSTRAINT chk_plan_calidad   CHECK (calidad IN ('SD', 'HD', '4K')),
    CONSTRAINT chk_plan_precio    CHECK (precio_mes > 0),
    CONSTRAINT chk_plan_pantallas CHECK (pantallas_max BETWEEN 1 AND 4),
    CONSTRAINT chk_plan_perfiles  CHECK (perfiles_max BETWEEN 1 AND 5)
);

COMMENT ON TABLE  PLANES              IS 'Planes de suscripción disponibles en QuindioFlix';
COMMENT ON COLUMN PLANES.id_plan      IS 'Identificador único del plan';
COMMENT ON COLUMN PLANES.nombre       IS 'Nombre comercial del plan (Básico, Estándar, Premium)';
COMMENT ON COLUMN PLANES.pantallas_max IS 'Máximo de pantallas simultáneas permitidas';
COMMENT ON COLUMN PLANES.calidad      IS 'Calidad de video: SD, HD o 4K';
COMMENT ON COLUMN PLANES.precio_mes   IS 'Precio mensual del plan en pesos colombianos (COP)';
COMMENT ON COLUMN PLANES.perfiles_max IS 'Máximo de perfiles por cuenta según el plan';


-- ============================================================
-- TABLA: USUARIOS
-- Registra a cada persona suscrita a la plataforma.
-- Un usuario puede referir a otros usuarios y tiene asociado un plan.
-- ============================================================
CREATE TABLE USUARIOS (
    id_usuario         NUMBER(10)      NOT NULL, -- Identificador único del usuario
    id_plan            NUMBER(5)       NOT NULL, -- Plan de suscripción activo
    referido_por       NUMBER(10),               -- Usuario que lo refirió (puede ser NULL)
    nombre             VARCHAR2(150)   NOT NULL, -- Nombre completo del usuario
    email              VARCHAR2(200)   NOT NULL, -- Correo electrónico (único)
    telefono           VARCHAR2(20),             -- Número de teléfono (opcional)
    fecha_nacimiento   DATE            NOT NULL, -- Fecha de nacimiento para control de edad
    ciudad             VARCHAR2(100)   NOT NULL, -- Ciudad de residencia en Colombia
    fecha_registro     DATE            NOT NULL, -- Fecha en que se registró en la plataforma
    estado_cuenta      VARCHAR2(15)    NOT NULL, -- Estado actual de la cuenta
    fecha_ultimo_pago  DATE,                     -- Última fecha de pago registrada
    CONSTRAINT pk_usuarios         PRIMARY KEY (id_usuario),
    CONSTRAINT uq_usr_email        UNIQUE (email),
    CONSTRAINT fk_usr_plan         FOREIGN KEY (id_plan)      REFERENCES PLANES(id_plan),
    CONSTRAINT fk_usr_referido     FOREIGN KEY (referido_por) REFERENCES USUARIOS(id_usuario),
    CONSTRAINT chk_usr_estado      CHECK (estado_cuenta IN ('activa', 'inactiva', 'suspendida'))
);

COMMENT ON TABLE  USUARIOS                  IS 'Suscriptores registrados en la plataforma QuindioFlix';
COMMENT ON COLUMN USUARIOS.id_usuario       IS 'Identificador único del usuario';
COMMENT ON COLUMN USUARIOS.id_plan          IS 'FK al plan de suscripción activo del usuario';
COMMENT ON COLUMN USUARIOS.referido_por     IS 'FK al usuario que lo invitó (autorreferencia, nullable)';
COMMENT ON COLUMN USUARIOS.nombre           IS 'Nombre completo del usuario';
COMMENT ON COLUMN USUARIOS.email            IS 'Correo electrónico único, usado para autenticación';
COMMENT ON COLUMN USUARIOS.telefono         IS 'Número de contacto opcional del usuario';
COMMENT ON COLUMN USUARIOS.fecha_nacimiento IS 'Fecha de nacimiento, usada para restricciones de contenido por edad';
COMMENT ON COLUMN USUARIOS.ciudad           IS 'Ciudad de residencia, útil para reportes por ciudad';
COMMENT ON COLUMN USUARIOS.fecha_registro   IS 'Fecha en que el usuario creó su cuenta';
COMMENT ON COLUMN USUARIOS.estado_cuenta    IS 'Estado: activa, inactiva (sin pago) o suspendida';
COMMENT ON COLUMN USUARIOS.fecha_ultimo_pago IS 'Fecha del último pago exitoso para control de vencimiento';


-- ============================================================
-- TABLA: PERFILES
-- Cada usuario puede tener uno o más perfiles dentro de su cuenta.
-- Los perfiles infantiles tienen acceso restringido al catálogo.
-- ============================================================
CREATE TABLE PERFILES (
    id_perfil   NUMBER(10)      NOT NULL, -- Identificador único del perfil
    id_usuario  NUMBER(10)      NOT NULL, -- Usuario propietario del perfil
    nombre      VARCHAR2(100)   NOT NULL, -- Nombre del perfil (ej. "Mamá", "Juanito")
    avatar      VARCHAR2(200),            -- URL o ruta del avatar del perfil
    tipo        VARCHAR2(10)    NOT NULL, -- Tipo de perfil: adulto o infantil
    popularidad NUMBER(10)      NOT NULL, -- Métrica de popularidad basada en reproducciones
    CONSTRAINT pk_perfiles      PRIMARY KEY (id_perfil),
    CONSTRAINT fk_perf_usuario  FOREIGN KEY (id_usuario) REFERENCES USUARIOS(id_usuario),
    CONSTRAINT chk_perf_tipo    CHECK (tipo IN ('adulto', 'infantil')),
    CONSTRAINT chk_perf_pop     CHECK (popularidad >= 0)
);

COMMENT ON TABLE  PERFILES             IS 'Perfiles de visualización dentro de una cuenta de usuario';
COMMENT ON COLUMN PERFILES.id_perfil   IS 'Identificador único del perfil';
COMMENT ON COLUMN PERFILES.id_usuario  IS 'FK al usuario dueño de este perfil';
COMMENT ON COLUMN PERFILES.nombre      IS 'Nombre personalizado del perfil';
COMMENT ON COLUMN PERFILES.avatar      IS 'URL o nombre del avatar seleccionado';
COMMENT ON COLUMN PERFILES.tipo        IS 'Tipo de perfil: adulto (acceso total) o infantil (solo TP, +7, +13)';
COMMENT ON COLUMN PERFILES.popularidad IS 'Contador de actividad del perfil (reproducciones, calificaciones, etc.)';


-- ============================================================
-- TABLA: PAGOS
-- Registra cada transacción de pago de suscripción mensual.
-- Permite llevar trazabilidad financiera y detectar cuentas morosas.
-- ============================================================
CREATE TABLE PAGOS (
    id_pago        NUMBER(10)      NOT NULL, -- Identificador único del pago
    id_usuario     NUMBER(10)      NOT NULL, -- Usuario que realizó el pago
    fecha_pago     DATE            NOT NULL, -- Fecha y hora en que se realizó el pago
    monto          NUMBER(10,2)    NOT NULL, -- Monto pagado (puede incluir descuento por referido)
    metodo_pago    VARCHAR2(20)    NOT NULL, -- Método de pago utilizado
    estado_pago    VARCHAR2(15)    NOT NULL, -- Estado de la transacción
    periodo_inicio DATE            NOT NULL, -- Inicio del período de suscripción cubierto
    periodo_fin    DATE            NOT NULL, -- Fin del período de suscripción cubierto
    CONSTRAINT pk_pagos           PRIMARY KEY (id_pago),
    CONSTRAINT fk_pago_usuario    FOREIGN KEY (id_usuario) REFERENCES USUARIOS(id_usuario),
    CONSTRAINT chk_pago_metodo    CHECK (metodo_pago IN ('tarjeta_credito', 'tarjeta_debito', 'PSE', 'Nequi', 'Daviplata')),
    CONSTRAINT chk_pago_estado    CHECK (estado_pago IN ('exitoso', 'fallido', 'pendiente', 'reembolsado')),
    CONSTRAINT chk_pago_monto     CHECK (monto >= 0),
    CONSTRAINT chk_pago_periodo   CHECK (periodo_fin > periodo_inicio)
);

COMMENT ON TABLE  PAGOS                IS 'Registro de pagos mensuales de suscripción';
COMMENT ON COLUMN PAGOS.id_pago        IS 'Identificador único del pago';
COMMENT ON COLUMN PAGOS.id_usuario     IS 'FK al usuario que realizó el pago';
COMMENT ON COLUMN PAGOS.fecha_pago     IS 'Fecha y hora exacta del pago';
COMMENT ON COLUMN PAGOS.monto          IS 'Monto efectivamente cobrado (puede tener descuento por referido)';
COMMENT ON COLUMN PAGOS.metodo_pago    IS 'Medio de pago: tarjeta_credito, tarjeta_debito, PSE, Nequi, Daviplata';
COMMENT ON COLUMN PAGOS.estado_pago    IS 'Estado de la transacción: exitoso, fallido, pendiente, reembolsado';
COMMENT ON COLUMN PAGOS.periodo_inicio IS 'Fecha de inicio del mes cubierto por el pago';
COMMENT ON COLUMN PAGOS.periodo_fin    IS 'Fecha de fin del mes cubierto por el pago';


-- ============================================================
-- TABLA: DEPARTAMENTOS
-- Organiza al personal de QuindioFlix en áreas funcionales.
-- Cada departamento tiene un jefe que es un empleado del mismo.
-- ============================================================
CREATE TABLE DEPARTAMENTOS (
    id_departamento NUMBER(5)       NOT NULL, -- Identificador único del departamento
    nombre          VARCHAR2(100)   NOT NULL, -- Nombre del departamento
    id_jefe         NUMBER(10),               -- Empleado que dirige el departamento (FK diferida)
    CONSTRAINT pk_departamentos PRIMARY KEY (id_departamento)
);

COMMENT ON TABLE  DEPARTAMENTOS                IS 'Departamentos funcionales de la empresa QuindioFlix';
COMMENT ON COLUMN DEPARTAMENTOS.id_departamento IS 'Identificador único del departamento';
COMMENT ON COLUMN DEPARTAMENTOS.nombre          IS 'Nombre del departamento (Tecnología, Contenido, Marketing, Soporte, Finanzas)';
COMMENT ON COLUMN DEPARTAMENTOS.id_jefe         IS 'FK al empleado que lidera el departamento (se define después de crear EMPLEADOS)';


-- ============================================================
-- TABLA: EMPLEADOS
-- Personal de QuindioFlix con jerarquía de supervisión interna.
-- Pueden publicar contenido (Contenido), resolver reportes (Soporte), etc.
-- ============================================================
CREATE TABLE EMPLEADOS (
    id_empleado        NUMBER(10)      NOT NULL, -- Identificador único del empleado
    id_departamento    NUMBER(5)       NOT NULL, -- Departamento al que pertenece
    id_supervisor      NUMBER(10),               -- Supervisor directo (autorreferencia, nullable)
    nombre             VARCHAR2(150)   NOT NULL, -- Nombre completo del empleado
    cargo              VARCHAR2(100)   NOT NULL, -- Cargo o título del empleado
    email              VARCHAR2(200)   NOT NULL, -- Correo corporativo único
    fecha_contratacion DATE            NOT NULL, -- Fecha de vinculación a la empresa
    CONSTRAINT pk_empleados       PRIMARY KEY (id_empleado),
    CONSTRAINT uq_emp_email       UNIQUE (email),
    CONSTRAINT fk_emp_depto       FOREIGN KEY (id_departamento) REFERENCES DEPARTAMENTOS(id_departamento),
    CONSTRAINT fk_emp_supervisor  FOREIGN KEY (id_supervisor)   REFERENCES EMPLEADOS(id_empleado)
);

COMMENT ON TABLE  EMPLEADOS                   IS 'Empleados de QuindioFlix con estructura jerárquica de supervisión';
COMMENT ON COLUMN EMPLEADOS.id_empleado       IS 'Identificador único del empleado';
COMMENT ON COLUMN EMPLEADOS.id_departamento   IS 'FK al departamento al que pertenece el empleado';
COMMENT ON COLUMN EMPLEADOS.id_supervisor     IS 'FK al supervisor directo (autorreferencia, un empleado puede supervisar a varios)';
COMMENT ON COLUMN EMPLEADOS.nombre            IS 'Nombre completo del empleado';
COMMENT ON COLUMN EMPLEADOS.cargo             IS 'Cargo o rol dentro de la empresa';
COMMENT ON COLUMN EMPLEADOS.email             IS 'Correo electrónico corporativo único';
COMMENT ON COLUMN EMPLEADOS.fecha_contratacion IS 'Fecha en que fue vinculado el empleado';


-- Ahora que EMPLEADOS existe, se puede agregar la FK del jefe de departamento
ALTER TABLE DEPARTAMENTOS
    ADD CONSTRAINT fk_depto_jefe FOREIGN KEY (id_jefe) REFERENCES EMPLEADOS(id_empleado);


-- ============================================================
-- TABLA: CATEGORIAS
-- Clasificación principal del contenido (películas, series, etc.)
-- ============================================================
CREATE TABLE CATEGORIAS (
    id_categoria NUMBER(5)       NOT NULL, -- Identificador único de la categoría
    nombre       VARCHAR2(80)    NOT NULL, -- Nombre de la categoría
    descripcion  VARCHAR2(300),            -- Descripción opcional de la categoría
    CONSTRAINT pk_categorias PRIMARY KEY (id_categoria)
);

COMMENT ON TABLE  CATEGORIAS              IS 'Categorías principales del catálogo (Película, Serie, Documental, Música, Podcast)';
COMMENT ON COLUMN CATEGORIAS.id_categoria IS 'Identificador único de la categoría';
COMMENT ON COLUMN CATEGORIAS.nombre       IS 'Nombre de la categoría de contenido';
COMMENT ON COLUMN CATEGORIAS.descripcion  IS 'Descripción opcional del tipo de contenido';


-- ============================================================
-- TABLA: GENEROS
-- Géneros artísticos que pueden aplicarse a cualquier contenido.
-- Un contenido puede tener múltiples géneros (relación N:M via CONTENIDO_GENERO).
-- ============================================================
CREATE TABLE GENEROS (
    id_genero NUMBER(5)       NOT NULL, -- Identificador único del género
    nombre    VARCHAR2(80)    NOT NULL, -- Nombre del género
    CONSTRAINT pk_generos PRIMARY KEY (id_genero)
);

COMMENT ON TABLE  GENEROS           IS 'Géneros artísticos disponibles para clasificar el contenido';
COMMENT ON COLUMN GENEROS.id_genero IS 'Identificador único del género';
COMMENT ON COLUMN GENEROS.nombre    IS 'Nombre del género (Acción, Comedia, Drama, Suspenso, etc.)';


-- ============================================================
-- TABLA: CONTENIDO
-- Núcleo del catálogo de QuindioFlix.
-- Representa cualquier ítem reproducible: película, serie, documental, música, podcast.
-- ============================================================
CREATE TABLE CONTENIDO (
    id_contenido        NUMBER(10)      NOT NULL, -- Identificador único del contenido
    id_categoria        NUMBER(5)       NOT NULL, -- Categoría principal (película, serie, etc.)
    id_empleado_pub     NUMBER(10)      NOT NULL, -- Empleado de Contenido responsable de la publicación
    titulo              VARCHAR2(300)   NOT NULL, -- Título del contenido
    anio_lanzamiento    NUMBER(4)       NOT NULL, -- Año original de estreno
    duracion_min        NUMBER(6),                -- Duración total en minutos (NULL para series/podcasts)
    sinopsis            VARCHAR2(4000),            -- Descripción o resumen del contenido
    tipo_contenido      VARCHAR2(20),             -- Tipo: pelicula, serie, documental, musica, podcast
    clasificacion_edad  VARCHAR2(5)     NOT NULL, -- Clasificación de edad para control de acceso
    fecha_agregado      DATE            NOT NULL, -- Fecha en que se incorporó al catálogo de la plataforma
    es_original         CHAR(1)         NOT NULL, -- 'S' si es producción original de QuindioFlix, 'N' si no
    popularidad         NUMBER(10)      NOT NULL, -- Métrica de popularidad (reproducciones, calificaciones)
    CONSTRAINT pk_contenido          PRIMARY KEY (id_contenido),
    CONSTRAINT fk_cont_cat           FOREIGN KEY (id_categoria)    REFERENCES CATEGORIAS(id_categoria),
    CONSTRAINT fk_cont_emp           FOREIGN KEY (id_empleado_pub) REFERENCES EMPLEADOS(id_empleado),
    CONSTRAINT chk_cont_clasificacion CHECK (clasificacion_edad IN ('TP', '+7', '+13', '+16', '+18')),
    CONSTRAINT chk_cont_original      CHECK (es_original IN ('S', 'N')),
    CONSTRAINT chk_cont_tipo          CHECK (tipo_contenido IN ('pelicula', 'serie', 'documental', 'musica', 'podcast')),
    CONSTRAINT chk_cont_anio          CHECK (anio_lanzamiento BETWEEN 1888 AND 2100),
    CONSTRAINT chk_cont_popularidad   CHECK (popularidad >= 0)
);

COMMENT ON TABLE  CONTENIDO                   IS 'Catálogo de contenido multimedia disponible en la plataforma';
COMMENT ON COLUMN CONTENIDO.id_contenido      IS 'Identificador único del ítem de contenido';
COMMENT ON COLUMN CONTENIDO.id_categoria      IS 'FK a la categoría principal del contenido';
COMMENT ON COLUMN CONTENIDO.id_empleado_pub   IS 'FK al empleado del área de Contenido que lo publicó';
COMMENT ON COLUMN CONTENIDO.titulo            IS 'Título oficial del contenido';
COMMENT ON COLUMN CONTENIDO.anio_lanzamiento  IS 'Año de estreno o lanzamiento original';
COMMENT ON COLUMN CONTENIDO.duracion_min      IS 'Duración en minutos; NULL para series y podcasts con episodios';
COMMENT ON COLUMN CONTENIDO.sinopsis          IS 'Resumen o descripción del contenido';
COMMENT ON COLUMN CONTENIDO.tipo_contenido    IS 'Tipo: pelicula, serie, documental, musica, podcast';
COMMENT ON COLUMN CONTENIDO.clasificacion_edad IS 'Clasificación de edad: TP, +7, +13, +16, +18';
COMMENT ON COLUMN CONTENIDO.fecha_agregado    IS 'Fecha en que el contenido fue agregado al catálogo de QuindioFlix';
COMMENT ON COLUMN CONTENIDO.es_original       IS 'S = producción propia de QuindioFlix; N = contenido externo';
COMMENT ON COLUMN CONTENIDO.popularidad       IS 'Puntuación de popularidad calculada a partir de reproducciones y calificaciones';


-- ============================================================
-- TABLA: CONTENIDO_GENERO
-- Relación N:M entre CONTENIDO y GENEROS.
-- Permite que un contenido pertenezca a múltiples géneros.
-- ============================================================
CREATE TABLE CONTENIDO_GENERO (
    id_contenido NUMBER(10) NOT NULL, -- FK al contenido
    id_genero    NUMBER(5)  NOT NULL, -- FK al género
    CONSTRAINT pk_cont_gen  PRIMARY KEY (id_contenido, id_genero),
    CONSTRAINT fk_cg_cont   FOREIGN KEY (id_contenido) REFERENCES CONTENIDO(id_contenido),
    CONSTRAINT fk_cg_gen    FOREIGN KEY (id_genero)    REFERENCES GENEROS(id_genero)
);

COMMENT ON TABLE  CONTENIDO_GENERO              IS 'Relación N:M entre contenido y géneros artísticos';
COMMENT ON COLUMN CONTENIDO_GENERO.id_contenido IS 'FK al contenido clasificado';
COMMENT ON COLUMN CONTENIDO_GENERO.id_genero    IS 'FK al género asignado al contenido';


-- ============================================================
-- TABLA: CONTENIDO_RELACIONADO
-- Asocia contenidos entre sí (secuela, precuela, spin-off, etc.)
-- La relación es entre dos contenidos del catálogo, con un tipo de relación.
-- ============================================================
CREATE TABLE CONTENIDO_RELACIONADO (
    id_contenido_1 NUMBER(10)      NOT NULL, -- Contenido origen de la relación
    id_contenido_2 NUMBER(10)      NOT NULL, -- Contenido destino de la relación
    tipo_relacion  VARCHAR2(30)    NOT NULL, -- Tipo de relación entre los contenidos
    descripcion    VARCHAR2(500),            -- Descripción adicional de la relación
    CONSTRAINT pk_cont_rel          PRIMARY KEY (id_contenido_1, id_contenido_2),
    CONSTRAINT fk_rel_cont1         FOREIGN KEY (id_contenido_1) REFERENCES CONTENIDO(id_contenido),
    CONSTRAINT fk_rel_cont2         FOREIGN KEY (id_contenido_2) REFERENCES CONTENIDO(id_contenido),
    CONSTRAINT chk_cr_tipo          CHECK (tipo_relacion IN ('secuela', 'precuela', 'remake', 'spin-off', 'version_extendida', 'adaptacion', 'otro')),
    CONSTRAINT chk_cr_no_self       CHECK (id_contenido_1 <> id_contenido_2)
);

COMMENT ON TABLE  CONTENIDO_RELACIONADO               IS 'Relaciones entre contenidos del catálogo (secuelas, spin-offs, etc.)';
COMMENT ON COLUMN CONTENIDO_RELACIONADO.id_contenido_1 IS 'FK al contenido de origen de la relación';
COMMENT ON COLUMN CONTENIDO_RELACIONADO.id_contenido_2 IS 'FK al contenido de destino de la relación';
COMMENT ON COLUMN CONTENIDO_RELACIONADO.tipo_relacion  IS 'Tipo: secuela, precuela, remake, spin-off, version_extendida, adaptacion, otro';
COMMENT ON COLUMN CONTENIDO_RELACIONADO.descripcion    IS 'Descripción libre de la relación entre los contenidos';


-- ============================================================
-- TABLA: TEMPORADAS
-- Organiza los episodios de series y podcasts en temporadas.
-- Solo aplica para contenidos de tipo 'serie' o 'podcast'.
-- ============================================================
CREATE TABLE TEMPORADAS (
    id_temporada     NUMBER(10)      NOT NULL, -- Identificador único de la temporada
    id_contenido     NUMBER(10)      NOT NULL, -- Serie o podcast al que pertenece
    numero_temporada NUMBER(3)       NOT NULL, -- Número ordinal de la temporada (1, 2, 3...)
    titulo           VARCHAR2(300),            -- Título opcional de la temporada
    anio             NUMBER(4),                -- Año de estreno de la temporada
    CONSTRAINT pk_temporadas    PRIMARY KEY (id_temporada),
    CONSTRAINT fk_temp_cont     FOREIGN KEY (id_contenido) REFERENCES CONTENIDO(id_contenido),
    CONSTRAINT uq_temp_num      UNIQUE (id_contenido, numero_temporada),
    CONSTRAINT chk_temp_num     CHECK (numero_temporada > 0)
);

COMMENT ON TABLE  TEMPORADAS                  IS 'Temporadas de series y podcasts del catálogo';
COMMENT ON COLUMN TEMPORADAS.id_temporada     IS 'Identificador único de la temporada';
COMMENT ON COLUMN TEMPORADAS.id_contenido     IS 'FK al contenido (serie o podcast) al que pertenece la temporada';
COMMENT ON COLUMN TEMPORADAS.numero_temporada IS 'Número de la temporada dentro de la serie (empieza en 1)';
COMMENT ON COLUMN TEMPORADAS.titulo           IS 'Subtítulo opcional de la temporada';
COMMENT ON COLUMN TEMPORADAS.anio             IS 'Año de estreno de la temporada';


-- ============================================================
-- TABLA: EPISODIOS
-- Representa cada episodio dentro de una temporada.
-- ============================================================
CREATE TABLE EPISODIOS (
    id_episodio     NUMBER(10)      NOT NULL, -- Identificador único del episodio
    id_temporada    NUMBER(10)      NOT NULL, -- Temporada a la que pertenece
    numero_episodio NUMBER(4)       NOT NULL, -- Número del episodio dentro de la temporada
    titulo          VARCHAR2(300)   NOT NULL, -- Título del episodio
    duracion_min    NUMBER(5),                -- Duración del episodio en minutos
    fecha_estreno   DATE,                     -- Fecha de estreno del episodio
    CONSTRAINT pk_episodios     PRIMARY KEY (id_episodio),
    CONSTRAINT fk_epis_temp     FOREIGN KEY (id_temporada) REFERENCES TEMPORADAS(id_temporada),
    CONSTRAINT uq_epis_num      UNIQUE (id_temporada, numero_episodio),
    CONSTRAINT chk_epis_num     CHECK (numero_episodio > 0)
);

COMMENT ON TABLE  EPISODIOS                  IS 'Episodios individuales de una temporada';
COMMENT ON COLUMN EPISODIOS.id_episodio      IS 'Identificador único del episodio';
COMMENT ON COLUMN EPISODIOS.id_temporada     IS 'FK a la temporada a la que pertenece el episodio';
COMMENT ON COLUMN EPISODIOS.numero_episodio  IS 'Número del episodio dentro de la temporada (empieza en 1)';
COMMENT ON COLUMN EPISODIOS.titulo           IS 'Título del episodio';
COMMENT ON COLUMN EPISODIOS.duracion_min     IS 'Duración del episodio en minutos';
COMMENT ON COLUMN EPISODIOS.fecha_estreno    IS 'Fecha en que el episodio estuvo disponible';


-- ============================================================
-- TABLA: REPRODUCCIONES
-- Registra cada sesión de reproducción de un perfil.
-- Permite análisis de consumo por dispositivo, hora, contenido, etc.
-- ============================================================
CREATE TABLE REPRODUCCIONES (
    id_reproduccion   NUMBER(10)      NOT NULL, -- Identificador único de la reproducción
    id_perfil         NUMBER(10)      NOT NULL, -- Perfil que realizó la reproducción
    id_contenido      NUMBER(10)      NOT NULL, -- Contenido reproducido
    id_episodio       NUMBER(10),               -- Episodio específico (solo para series/podcasts)
    fecha_hora_inicio DATE            NOT NULL, -- Fecha y hora de inicio de la reproducción
    fecha_hora_fin    DATE,                     -- Fecha y hora de fin (NULL si no terminó)
    dispositivo       VARCHAR2(20)    NOT NULL, -- Tipo de dispositivo utilizado
    porcentaje_avance NUMBER(5,2)    NOT NULL, -- Porcentaje del contenido visualizado (0-100)
    CONSTRAINT pk_reproducciones   PRIMARY KEY (id_reproduccion),
    CONSTRAINT fk_rep_perfil       FOREIGN KEY (id_perfil)    REFERENCES PERFILES(id_perfil),
    CONSTRAINT fk_rep_cont         FOREIGN KEY (id_contenido) REFERENCES CONTENIDO(id_contenido),
    CONSTRAINT fk_rep_epis         FOREIGN KEY (id_episodio)  REFERENCES EPISODIOS(id_episodio),
    CONSTRAINT chk_rep_dispositivo CHECK (dispositivo IN ('celular', 'tablet', 'TV', 'computador')),
    CONSTRAINT chk_rep_porcentaje  CHECK (porcentaje_avance BETWEEN 0 AND 100),
    CONSTRAINT chk_rep_fechas      CHECK (fecha_hora_fin IS NULL OR fecha_hora_fin >= fecha_hora_inicio)
);

COMMENT ON TABLE  REPRODUCCIONES                   IS 'Registro de cada sesión de reproducción de un perfil';
COMMENT ON COLUMN REPRODUCCIONES.id_reproduccion   IS 'Identificador único de la reproducción';
COMMENT ON COLUMN REPRODUCCIONES.id_perfil         IS 'FK al perfil que inició la reproducción';
COMMENT ON COLUMN REPRODUCCIONES.id_contenido      IS 'FK al contenido reproducido';
COMMENT ON COLUMN REPRODUCCIONES.id_episodio       IS 'FK al episodio específico (NULL para películas, documentales, música)';
COMMENT ON COLUMN REPRODUCCIONES.fecha_hora_inicio IS 'Fecha y hora en que comenzó la reproducción';
COMMENT ON COLUMN REPRODUCCIONES.fecha_hora_fin    IS 'Fecha y hora de finalización; NULL si aún está en progreso';
COMMENT ON COLUMN REPRODUCCIONES.dispositivo       IS 'Dispositivo usado: celular, tablet, TV, computador';
COMMENT ON COLUMN REPRODUCCIONES.porcentaje_avance IS 'Porcentaje del contenido visto (0 a 100)';


-- ============================================================
-- TABLA: FAVORITOS
-- Lista personal de contenidos guardados por cada perfil.
-- ============================================================
CREATE TABLE FAVORITOS (
    id_perfil      NUMBER(10)  NOT NULL, -- Perfil que agregó el favorito
    id_contenido   NUMBER(10)  NOT NULL, -- Contenido marcado como favorito
    fecha_agregado DATE        NOT NULL, -- Fecha en que se agregó a la lista
    CONSTRAINT pk_favoritos   PRIMARY KEY (id_perfil, id_contenido),
    CONSTRAINT fk_fav_perfil  FOREIGN KEY (id_perfil)    REFERENCES PERFILES(id_perfil),
    CONSTRAINT fk_fav_cont    FOREIGN KEY (id_contenido) REFERENCES CONTENIDO(id_contenido)
);

COMMENT ON TABLE  FAVORITOS               IS 'Lista personal de contenidos favoritos de cada perfil';
COMMENT ON COLUMN FAVORITOS.id_perfil     IS 'FK al perfil que marcó el contenido como favorito';
COMMENT ON COLUMN FAVORITOS.id_contenido  IS 'FK al contenido marcado como favorito';
COMMENT ON COLUMN FAVORITOS.fecha_agregado IS 'Fecha en que el contenido fue agregado a la lista de favoritos';


-- ============================================================
-- TABLA: CALIFICACIONES
-- Permite a los perfiles puntuar y reseñar el contenido.
-- Un perfil solo puede calificar una vez cada contenido.
-- ============================================================
CREATE TABLE CALIFICACIONES (
    id_calificacion    NUMBER(10)      NOT NULL, -- Identificador único de la calificación
    id_perfil          NUMBER(10)      NOT NULL, -- Perfil que realizó la calificación
    id_contenido       NUMBER(10)      NOT NULL, -- Contenido calificado
    estrellas          NUMBER(1)       NOT NULL, -- Puntaje de 1 a 5 estrellas
    resena             VARCHAR2(4000),            -- Reseña escrita opcional
    fecha_calificacion DATE            NOT NULL, -- Fecha de la calificación
    CONSTRAINT pk_calificaciones   PRIMARY KEY (id_calificacion),
    CONSTRAINT uq_cal_perf_cont    UNIQUE (id_perfil, id_contenido),
    CONSTRAINT fk_cal_perfil       FOREIGN KEY (id_perfil)    REFERENCES PERFILES(id_perfil),
    CONSTRAINT fk_cal_cont         FOREIGN KEY (id_contenido) REFERENCES CONTENIDO(id_contenido),
    CONSTRAINT chk_cal_estrellas   CHECK (estrellas BETWEEN 1 AND 5)
);

COMMENT ON TABLE  CALIFICACIONES                    IS 'Calificaciones y reseñas de contenido realizadas por los perfiles';
COMMENT ON COLUMN CALIFICACIONES.id_calificacion    IS 'Identificador único de la calificación';
COMMENT ON COLUMN CALIFICACIONES.id_perfil          IS 'FK al perfil que calificó el contenido';
COMMENT ON COLUMN CALIFICACIONES.id_contenido       IS 'FK al contenido calificado';
COMMENT ON COLUMN CALIFICACIONES.estrellas          IS 'Puntaje del 1 al 5 (1 = muy malo, 5 = excelente)';
COMMENT ON COLUMN CALIFICACIONES.resena             IS 'Texto libre de reseña del contenido (opcional)';
COMMENT ON COLUMN CALIFICACIONES.fecha_calificacion IS 'Fecha en que se registró la calificación';


-- ============================================================
-- TABLA: REPORTES
-- Registra denuncias de contenido inapropiado realizadas por perfiles.
-- Los moderadores (empleados de Soporte) las atienden y resuelven.
-- ============================================================
CREATE TABLE REPORTES (
    id_reporte           NUMBER(10)      NOT NULL, -- Identificador único del reporte
    id_perfil_reporter   NUMBER(10)      NOT NULL, -- Perfil que realizó el reporte
    id_contenido         NUMBER(10)      NOT NULL, -- Contenido reportado
    motivo               VARCHAR2(500)   NOT NULL, -- Razón del reporte
    fecha_reporte        DATE            NOT NULL, -- Fecha en que se generó el reporte
    estado_reporte       VARCHAR2(15)    NOT NULL, -- Estado del proceso de revisión
    id_moderador         NUMBER(10),               -- Empleado de Soporte que atiende el reporte
    fecha_resolucion     DATE,                     -- Fecha en que el moderador resolvió el reporte
    resolucion           VARCHAR2(500),            -- Descripción de la decisión tomada
    CONSTRAINT pk_reportes       PRIMARY KEY (id_reporte),
    CONSTRAINT fk_rep_perf       FOREIGN KEY (id_perfil_reporter) REFERENCES PERFILES(id_perfil),
    CONSTRAINT fk_rep_contenido       FOREIGN KEY (id_contenido)       REFERENCES CONTENIDO(id_contenido),
    CONSTRAINT fk_rep_moderador  FOREIGN KEY (id_moderador)       REFERENCES EMPLEADOS(id_empleado),
    CONSTRAINT chk_rpt_estado    CHECK (estado_reporte IN ('pendiente', 'en_revision', 'resuelto', 'rechazado')),
    CONSTRAINT chk_rpt_fechas    CHECK (fecha_resolucion IS NULL OR fecha_resolucion >= fecha_reporte)
);

COMMENT ON TABLE  REPORTES                     IS 'Reportes de contenido inapropiado realizados por usuarios';
COMMENT ON COLUMN REPORTES.id_reporte          IS 'Identificador único del reporte';
COMMENT ON COLUMN REPORTES.id_perfil_reporter  IS 'FK al perfil que generó el reporte';
COMMENT ON COLUMN REPORTES.id_contenido        IS 'FK al contenido reportado como inapropiado';
COMMENT ON COLUMN REPORTES.motivo              IS 'Razón por la que el usuario reporta el contenido';
COMMENT ON COLUMN REPORTES.fecha_reporte       IS 'Fecha en que se presentó el reporte';
COMMENT ON COLUMN REPORTES.estado_reporte      IS 'Estado: pendiente, en_revision, resuelto, rechazado';
COMMENT ON COLUMN REPORTES.id_moderador        IS 'FK al empleado de Soporte asignado para revisar el reporte';
COMMENT ON COLUMN REPORTES.fecha_resolucion    IS 'Fecha en que el moderador cerró el reporte';
COMMENT ON COLUMN REPORTES.resolucion          IS 'Decisión o acción tomada por el moderador';


-- ============================================================
-- FIN DEL SCRIPT DDL - QUINDIOFLIX
-- ============================================================