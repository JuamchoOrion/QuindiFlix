-- ============================================================
-- 3.3.1 ESPECIFICACIÓN DE TRANSACCIONES
-- ============================================================

-- ------------------------------------------------------------
-- A) Transacción de registro completo
-- ------------------------------------------------------------
DECLARE

BEGIN

    INSERT INTO USUARIOS VALUES (
        200,
        1,
        NULL,
        'Nuevo Usuario',
        'nuevo@correo.com',
        '3009999999',
        TO_DATE('2000-01-01','YYYY-MM-DD'),
        'Armenia',
        SYSDATE,
        'activa',
        SYSDATE
    );

    INSERT INTO PERFILES VALUES (
        200,
        200,
        'Principal',
        'principal.png',
        'adulto',
        0
    );

    INSERT INTO PAGOS VALUES (
        200,
        200,
        SYSDATE,
        18900,
        'PSE',
        'exitoso',
        SYSDATE,
        SYSDATE + 30
    );

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('TRANSACCION CONFIRMADA');

EXCEPTION

    WHEN OTHERS THEN

        ROLLBACK;

        DBMS_OUTPUT.PUT_LINE('TRANSACCION REVERTIDA');

END;
/

--PRUEBA

SET SERVEROUTPUT ON;
SELECT *
FROM USUARIOS
WHERE id_usuario = 200;

SET SERVEROUTPUT ON;
SELECT *
FROM PERFILES
WHERE id_usuario = 200;

SET SERVEROUTPUT ON;
SELECT *
FROM PAGOS
WHERE id_usuario = 200;

-- ------------------------------------------------------------
-- B) Transacción de renovación mensual
-- ------------------------------------------------------------

SET SERVEROUTPUT ON;

DECLARE

    CURSOR c_usuarios IS
        SELECT
            id_usuario,
            id_plan
        FROM USUARIOS
        WHERE estado_cuenta = 'activa';

    v_precio PLANES.precio_mes%TYPE;

BEGIN

    FOR r IN c_usuarios LOOP

        SAVEPOINT inicio_usuario;

        BEGIN

            SELECT precio_mes
            INTO v_precio
            FROM PLANES
            WHERE id_plan = r.id_plan;

            INSERT INTO PAGOS VALUES (

                500 + r.id_usuario,
                r.id_usuario,
                SYSDATE,
                v_precio,
                'PSE',
                'exitoso',
                SYSDATE,
                SYSDATE + 30

            );

            UPDATE USUARIOS
            SET fecha_ultimo_pago = SYSDATE
            WHERE id_usuario = r.id_usuario;

            DBMS_OUTPUT.PUT_LINE(
                'Usuario ' || r.id_usuario || ' renovado'
            );

        EXCEPTION

            WHEN OTHERS THEN

                ROLLBACK TO inicio_usuario;

                DBMS_OUTPUT.PUT_LINE(
                    'Error en usuario ' || r.id_usuario
                );

        END;

    END LOOP;

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('RENOVACION FINALIZADA');

END;
/

--PRUEBA

SELECT
    id_pago,
    id_usuario,
    monto,
    estado_pago
FROM PAGOS
WHERE id_pago >= 501
ORDER BY id_pago;


-- ------------------------------------------------------------
-- C) Transacción de eliminación de cuenta
-- ------------------------------------------------------------

SET SERVEROUTPUT ON;

DECLARE

    v_id_usuario NUMBER := 200;

BEGIN

    DELETE FROM CALIFICACIONES
    WHERE id_perfil IN (

        SELECT id_perfil
        FROM PERFILES
        WHERE id_usuario = v_id_usuario

    );

    DELETE FROM FAVORITOS
    WHERE id_perfil IN (

        SELECT id_perfil
        FROM PERFILES
        WHERE id_usuario = v_id_usuario

    );

    DELETE FROM REPRODUCCIONES
    WHERE id_perfil IN (

        SELECT id_perfil
        FROM PERFILES
        WHERE id_usuario = v_id_usuario

    );

    DELETE FROM PERFILES
    WHERE id_usuario = v_id_usuario;

    DELETE FROM PAGOS
    WHERE id_usuario = v_id_usuario;

    DELETE FROM USUARIOS
    WHERE id_usuario = v_id_usuario;

    COMMIT;

    DBMS_OUTPUT.PUT_LINE(
        'CUENTA ELIMINADA CORRECTAMENTE'
    );

EXCEPTION

    WHEN OTHERS THEN

        ROLLBACK;

        DBMS_OUTPUT.PUT_LINE(
            'ERROR AL ELIMINAR LA CUENTA'
        );

END;
/

--PRUEBA

SELECT *
FROM USUARIOS
WHERE id_usuario = 200;


-- ============================================================
-- 3.3.2 CONCURRENCIA DE DATOS
-- ============================================================

-- ============================================================
-- SESION 1
-- Bloquea el usuario 1 para cambio de plan
-- ============================================================

SET SERVEROUTPUT ON;

DECLARE

    v_plan NUMBER;

BEGIN

    DBMS_OUTPUT.PUT_LINE('SESION 1 INICIADA');

    SELECT id_plan
    INTO v_plan
    FROM USUARIOS
    WHERE id_usuario = 1
    FOR UPDATE;

    DBMS_OUTPUT.PUT_LINE('Usuario bloqueado');
    DBMS_OUTPUT.PUT_LINE('Plan actual: ' || v_plan);

    DBMS_LOCK.SLEEP(40);

    UPDATE USUARIOS
    SET id_plan = 3
    WHERE id_usuario = 1;

    DBMS_OUTPUT.PUT_LINE('Plan actualizado a Premium');

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('COMMIT REALIZADO');

END;
/

-- ============================================================
-- SESION 2
-- Intenta modificar el mismo usuario
-- ============================================================

SET SERVEROUTPUT ON;

DECLARE

    v_plan NUMBER;

BEGIN

    DBMS_OUTPUT.PUT_LINE('SESION 2 INICIADA');

    SELECT id_plan
    INTO v_plan
    FROM USUARIOS
    WHERE id_usuario = 1
    FOR UPDATE;

    DBMS_OUTPUT.PUT_LINE('Bloqueo liberado');

    UPDATE USUARIOS
    SET id_plan = 2
    WHERE id_usuario = 1;

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('Plan cambiado a Estandar');

END;
/

--PRUEBA

SELECT id_usuario, id_plan
FROM USUARIOS
WHERE id_usuario = 1;