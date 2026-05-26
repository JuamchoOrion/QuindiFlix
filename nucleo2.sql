-- ============================================================
-- NUCLEO 2 - PL/SQL
-- QUINDIOFLIX
-- ============================================================



-- ============================================================
-- 3.2.1 CURSORES
-- ============================================================

-- ------------------------------------------------------------
-- A) Usuarios con suscripcion vencida
-- ------------------------------------------------------------
SET SERVEROUTPUT ON;
DECLARE

    CURSOR c_morosos IS
        SELECT
            u.nombre,
            u.email,
            p.nombre AS plan,
            TRUNC(SYSDATE - u.fecha_ultimo_pago) AS dias_mora,
            pl.precio_mes AS monto_adeudado
        FROM USUARIOS u
        JOIN PLANES pl
            ON u.id_plan = pl.id_plan
        JOIN PLANES p
            ON u.id_plan = p.id_plan
        WHERE SYSDATE - u.fecha_ultimo_pago > 30;

BEGIN

    FOR r IN c_morosos LOOP

        DBMS_OUTPUT.PUT_LINE(
            'Usuario: ' || r.nombre ||
            ' | Email: ' || r.email ||
            ' | Plan: ' || r.plan ||
            ' | Dias mora: ' || r.dias_mora ||
            ' | Deuda: ' || r.monto_adeudado
        );

    END LOOP;

END;
/
-- ------------------------------------------------------------
-- B) Actualizar popularidad segun reproducciones completas
-- ------------------------------------------------------------
SET SERVEROUTPUT ON;
DECLARE

    CURSOR c_popularidad IS
        SELECT
            id_contenido,
            COUNT(*) AS total_completas
        FROM REPRODUCCIONES
        WHERE porcentaje_avance >= 90
        GROUP BY id_contenido;

BEGIN

    FOR r IN c_popularidad LOOP

        UPDATE CONTENIDO
        SET popularidad = r.total_completas
        WHERE id_contenido = r.id_contenido;

        DBMS_OUTPUT.PUT_LINE(
            'Contenido ' || r.id_contenido ||
            ' actualizado a popularidad = ' ||
            r.total_completas
        );

    END LOOP;

END;
/
-- ============================================================
-- 3.2.2 PROCEDIMIENTOS ALMACENADOS
-- ============================================================

-- ------------------------------------------------------------
-- A) SP_REGISTRAR_USUARIO
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE SP_REGISTRAR_USUARIO (

    p_id_usuario        IN NUMBER,
    p_id_plan           IN NUMBER,
    p_nombre            IN VARCHAR2,
    p_email             IN VARCHAR2,
    p_telefono          IN VARCHAR2,
    p_fecha_nacimiento  IN DATE,
    p_ciudad            IN VARCHAR2

)

IS

    v_count NUMBER;
    v_precio NUMBER;

    ex_email_existente EXCEPTION;

BEGIN

    SELECT COUNT(*)
    INTO v_count
    FROM USUARIOS
    WHERE email = p_email;

    IF v_count > 0 THEN
        RAISE ex_email_existente;
    END IF;

    SELECT precio_mes
    INTO v_precio
    FROM PLANES
    WHERE id_plan = p_id_plan;

    INSERT INTO USUARIOS VALUES (
        p_id_usuario,
        p_id_plan,
        NULL,
        p_nombre,
        p_email,
        p_telefono,
        p_fecha_nacimiento,
        p_ciudad,
        SYSDATE,
        'activa',
        SYSDATE
    );

    INSERT INTO PERFILES VALUES (
        p_id_usuario,
        p_id_usuario,
        'Principal',
        NULL,
        'adulto',
        0
    );

    INSERT INTO PAGOS VALUES (
        p_id_usuario,
        p_id_usuario,
        SYSDATE,
        v_precio,
        'PSE',
        'exitoso',
        SYSDATE,
        SYSDATE + 30
    );

    COMMIT;

EXCEPTION

    WHEN ex_email_existente THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: El email ya existe');

    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: El plan no existe');

END;
/
-- ------------------------------------------------------------
-- B) SP_CAMBIAR_PLAN
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE SP_CAMBIAR_PLAN (

    p_id_usuario IN NUMBER,
    p_nuevo_plan IN NUMBER

)

IS

    v_perfiles NUMBER;
    v_max_perfiles NUMBER;

    ex_demasiados_perfiles EXCEPTION;

BEGIN

    SELECT COUNT(*)
    INTO v_perfiles
    FROM PERFILES
    WHERE id_usuario = p_id_usuario;

    SELECT perfiles_max
    INTO v_max_perfiles
    FROM PLANES
    WHERE id_plan = p_nuevo_plan;

    IF v_perfiles > v_max_perfiles THEN
        RAISE ex_demasiados_perfiles;
    END IF;

    UPDATE USUARIOS
    SET id_plan = p_nuevo_plan
    WHERE id_usuario = p_id_usuario;

    COMMIT;

EXCEPTION

    WHEN ex_demasiados_perfiles THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'El usuario supera el limite de perfiles del nuevo plan'
        );

END;
/
-- ------------------------------------------------------------
-- C) SP_REPORTE_CONSUMO
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE SP_REPORTE_CONSUMO (

    p_id_usuario IN NUMBER,
    p_fecha_inicio IN DATE,
    p_fecha_fin IN DATE

)

IS

BEGIN

    FOR r IN (

        SELECT
            pf.nombre AS perfil,
            cat.nombre AS categoria,
            COUNT(rp.id_reproduccion) AS total_reproducciones,
            SUM(
                NVL(ep.duracion_min, c.duracion_min)
            ) AS tiempo_total
        FROM PERFILES pf
        JOIN REPRODUCCIONES rp
            ON pf.id_perfil = rp.id_perfil
        JOIN CONTENIDO c
            ON rp.id_contenido = c.id_contenido
        JOIN CATEGORIAS cat
            ON c.id_categoria = cat.id_categoria
        LEFT JOIN EPISODIOS ep
            ON rp.id_episodio = ep.id_episodio
        WHERE pf.id_usuario = p_id_usuario
        AND rp.fecha_hora_inicio BETWEEN p_fecha_inicio AND p_fecha_fin
        GROUP BY pf.nombre, cat.nombre

    )

    LOOP

        DBMS_OUTPUT.PUT_LINE(
            'Perfil: ' || r.perfil ||
            ' | Categoria: ' || r.categoria ||
            ' | Reproducciones: ' || r.total_reproducciones ||
            ' | Tiempo: ' || r.tiempo_total || ' min'
        );

    END LOOP;

END;
/-- ============================================================
-- 3.2.3 FUNCIONES
-- ============================================================

-- ------------------------------------------------------------
-- A) FN_CALCULAR_MONTO
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION FN_CALCULAR_MONTO (

    p_id_usuario IN NUMBER

)

RETURN NUMBER

IS

    v_precio NUMBER;
    v_meses NUMBER;

BEGIN

    SELECT
        p.precio_mes,
        MONTHS_BETWEEN(SYSDATE, u.fecha_registro)
    INTO
        v_precio,
        v_meses
    FROM USUARIOS u
    JOIN PLANES p
        ON u.id_plan = p.id_plan
    WHERE u.id_usuario = p_id_usuario;

    IF v_meses > 24 THEN
        RETURN v_precio * 0.85;

    ELSIF v_meses > 12 THEN
        RETURN v_precio * 0.90;

    ELSE
        RETURN v_precio;

    END IF;

END;
/

-- ============================================================
-- PRUEBA FN_CALCULAR_MONTO
-- ============================================================

SELECT
    id_usuario,
    nombre,
    FN_CALCULAR_MONTO(id_usuario) AS monto_calculado
FROM USUARIOS
WHERE id_usuario IN (1,10,20);



-- ------------------------------------------------------------
-- B) FN_CONTENIDO_RECOMENDADO
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION FN_CONTENIDO_RECOMENDADO (

    p_id_perfil IN NUMBER

)

RETURN VARCHAR2

IS

    v_titulo VARCHAR2(300);

BEGIN

    SELECT titulo
    INTO v_titulo
    FROM (

        SELECT
            c.titulo,
            COUNT(*) AS total

        FROM REPRODUCCIONES r

        JOIN CONTENIDO c
            ON r.id_contenido = c.id_contenido

        JOIN CONTENIDO_GENERO cg
            ON c.id_contenido = cg.id_contenido

        WHERE cg.id_genero IN (

            SELECT cg2.id_genero

            FROM REPRODUCCIONES r2

            JOIN CONTENIDO_GENERO cg2
                ON r2.id_contenido = cg2.id_contenido

            WHERE r2.id_perfil = p_id_perfil

            GROUP BY cg2.id_genero

            ORDER BY COUNT(*) DESC

            FETCH FIRST 1 ROWS ONLY

        )

        GROUP BY c.titulo

        ORDER BY total DESC

    )

    WHERE ROWNUM = 1;

    RETURN v_titulo;

END;
/

-- ============================================================
-- PRUEBA FN_CONTENIDO_RECOMENDADO
-- ============================================================

SELECT
    id_perfil,
    nombre,
    FN_CONTENIDO_RECOMENDADO(id_perfil) AS recomendado
FROM PERFILES
WHERE id_perfil IN (1,5,10);



-- ============================================================
-- 3.2.5 TRIGGERS
-- ============================================================

-- ------------------------------------------------------------
-- A) Validar cuenta activa en reproducciones
-- ------------------------------------------------------------

CREATE OR REPLACE TRIGGER TRG_REPRODUCCION_ACTIVA

BEFORE INSERT ON REPRODUCCIONES
FOR EACH ROW

DECLARE

    v_estado VARCHAR2(15);

BEGIN

    SELECT u.estado_cuenta
    INTO v_estado
    FROM USUARIOS u
    JOIN PERFILES p
        ON u.id_usuario = p.id_usuario
    WHERE p.id_perfil = :NEW.id_perfil;

    IF LOWER(v_estado) <> 'activa' THEN

        RAISE_APPLICATION_ERROR(
            -20002,
            'La cuenta del usuario no esta activa'
        );

    END IF;

END;
/

-- ============================================================
-- PRUEBA TRG_REPRODUCCION_ACTIVA
-- ============================================================

UPDATE USUARIOS
SET estado_cuenta = 'suspendida'
WHERE id_usuario = 7;

INSERT INTO REPRODUCCIONES VALUES (
    999,
    7,
    1,
    NULL,
    SYSDATE,
    SYSDATE + (1/24),
    'TV',
    80
);

-- Debe lanzar error:
-- La cuenta del usuario no esta activa



-- ------------------------------------------------------------
-- B) Limite de perfiles por plan
-- ------------------------------------------------------------

CREATE OR REPLACE TRIGGER TRG_LIMITE_PERFILES

BEFORE INSERT ON PERFILES
FOR EACH ROW

DECLARE

    v_total NUMBER;
    v_max NUMBER;

BEGIN

    SELECT COUNT(*)
    INTO v_total
    FROM PERFILES
    WHERE id_usuario = :NEW.id_usuario;

    SELECT pl.perfiles_max
    INTO v_max
    FROM USUARIOS u
    JOIN PLANES pl
        ON u.id_plan = pl.id_plan
    WHERE u.id_usuario = :NEW.id_usuario;

    IF v_total >= v_max THEN

        RAISE_APPLICATION_ERROR(
            -20003,
            'El usuario supero el limite de perfiles'
        );

    END IF;

END;
/

-- ============================================================
-- PRUEBA TRG_LIMITE_PERFILES
-- ============================================================

INSERT INTO PERFILES VALUES (
    999,
    1,
    'Extra',
    'extra.png',
    'adulto',
    0
);

-- Si el usuario ya alcanzó el límite, debe fallar



-- ------------------------------------------------------------
-- C) Verificar reproduccion antes de calificar
-- ------------------------------------------------------------

CREATE OR REPLACE TRIGGER TRG_CALIFICACION_REPRODUCCION

BEFORE INSERT ON CALIFICACIONES
FOR EACH ROW

DECLARE

    v_total NUMBER;

BEGIN

    SELECT COUNT(*)
    INTO v_total
    FROM REPRODUCCIONES
    WHERE id_perfil = :NEW.id_perfil
    AND id_contenido = :NEW.id_contenido
    AND porcentaje_avance >= 50;

    IF v_total = 0 THEN

        RAISE_APPLICATION_ERROR(
            -20004,
            'Debe haber visto al menos el 50% del contenido'
        );

    END IF;

END;
/

-- ============================================================
-- PRUEBA TRG_CALIFICACION_REPRODUCCION
-- ============================================================

INSERT INTO CALIFICACIONES VALUES (
    999,
    2,
    40,
    5,
    'Excelente',
    SYSDATE
);

-- Debe fallar si el perfil no vio al menos 50%



-- ------------------------------------------------------------
-- D) Actualizar estado luego de pago exitoso
-- ------------------------------------------------------------

CREATE OR REPLACE TRIGGER TRG_PAGO_EXITOSO

AFTER INSERT ON PAGOS

BEGIN

    UPDATE USUARIOS u
    SET
        estado_cuenta = 'activa',
        fecha_ultimo_pago = (

            SELECT MAX(p.fecha_pago)
            FROM PAGOS p
            WHERE p.id_usuario = u.id_usuario
            AND p.estado_pago = 'exitoso'

        )

    WHERE u.id_usuario IN (

        SELECT id_usuario
        FROM PAGOS
        WHERE estado_pago = 'exitoso'

    );

END;
/

-- ============================================================
-- PRUEBA TRG_PAGO_EXITOSO
-- ============================================================

UPDATE USUARIOS
SET estado_cuenta = 'inactiva'
WHERE id_usuario = 15;

SELECT id_usuario, estado_cuenta
FROM USUARIOS
WHERE id_usuario = 15;

INSERT INTO PAGOS VALUES (
    999,
    15,
    SYSDATE,
    28900,
    'PSE',
    'exitoso',
    SYSDATE,
    SYSDATE + 30
);

SELECT
    id_usuario,
    estado_cuenta,
    fecha_ultimo_pago
FROM USUARIOS
WHERE id_usuario = 15;