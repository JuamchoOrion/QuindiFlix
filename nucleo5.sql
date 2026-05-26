-- ============================================================
-- 3.5.1 ROLES
-- ============================================================

-- ------------------------------------------------------------
-- ROL_ADMIN
-- ------------------------------------------------------------

CREATE ROLE ROL_ADMIN;

GRANT ALL PRIVILEGES TO ROL_ADMIN;

GRANT EXECUTE ANY PROCEDURE TO ROL_ADMIN;

CREATE ROLE ROL_ANALISTA;

GRANT SELECT ANY TABLE TO ROL_ANALISTA;

GRANT EXECUTE ON SP_REPORTE_CONSUMO TO ROL_ANALISTA;

GRANT EXECUTE ON FN_CALCULAR_MONTO TO ROL_ANALISTA;

GRANT EXECUTE ON FN_CONTENIDO_RECOMENDADO TO ROL_ANALISTA;

-- ------------------------------------------------------------
-- ROL_SOPORTE
-- ------------------------------------------------------------

CREATE ROLE ROL_SOPORTE;

GRANT SELECT ON USUARIOS TO ROL_SOPORTE;
GRANT SELECT ON PERFILES TO ROL_SOPORTE;
GRANT SELECT ON PAGOS TO ROL_SOPORTE;

GRANT INSERT, UPDATE ON PAGOS TO ROL_SOPORTE;

GRANT EXECUTE ON SP_CAMBIAR_PLAN TO ROL_SOPORTE;

-- ------------------------------------------------------------
-- ROL_CONTENIDO
-- ------------------------------------------------------------

CREATE ROLE ROL_CONTENIDO;

GRANT SELECT, INSERT, UPDATE, DELETE ON CONTENIDO TO ROL_CONTENIDO;

GRANT SELECT, INSERT, UPDATE, DELETE ON TEMPORADAS TO ROL_CONTENIDO;

GRANT SELECT, INSERT, UPDATE, DELETE ON EPISODIOS TO ROL_CONTENIDO;

GRANT SELECT, INSERT, UPDATE, DELETE ON GENEROS TO ROL_CONTENIDO;

GRANT SELECT ON REPRODUCCIONES TO ROL_CONTENIDO;

GRANT SELECT ON CALIFICACIONES TO ROL_CONTENIDO;

-- ============================================================
-- PROFILE DE SEGURIDAD
-- ============================================================

CREATE PROFILE PERFIL_SEGURIDAD LIMIT

    SESSIONS_PER_USER 2
    IDLE_TIME 10
    FAILED_LOGIN_ATTEMPTS 3
    PASSWORD_LIFE_TIME 30;
    
-- ============================================================
-- USUARIOS ORACLE
-- ============================================================

CREATE USER admin_qf
IDENTIFIED BY admin123
PROFILE PERFIL_SEGURIDAD;

CREATE USER analista_qf
IDENTIFIED BY analista123
PROFILE PERFIL_SEGURIDAD;

CREATE USER soporte_qf
IDENTIFIED BY soporte123
PROFILE PERFIL_SEGURIDAD;

CREATE USER contenido_qf
IDENTIFIED BY contenido123
PROFILE PERFIL_SEGURIDAD;

GRANT CREATE SESSION TO admin_qf;
GRANT CREATE SESSION TO analista_qf;
GRANT CREATE SESSION TO soporte_qf;
GRANT CREATE SESSION TO contenido_qf;

GRANT ROL_ADMIN TO admin_qf;
GRANT ROL_ANALISTA TO analista_qf;
GRANT ROL_SOPORTE TO soporte_qf;
GRANT ROL_CONTENIDO TO contenido_qf;