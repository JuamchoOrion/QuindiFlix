-- ============================================================
-- 3.1.1 CONSULTAS PARAMETRIZADAS
-- ============================================================

-- ------------------------------------------------------------
-- A) Top 10 contenido más reproducido por ciudad
-- ------------------------------------------------------------

DEFINE ciudad = 'Bogota';

SELECT *
FROM (
    SELECT
        u.ciudad,
        c.titulo,
        COUNT(r.id_reproduccion) AS total_reproducciones
    FROM REPRODUCCIONES r
    JOIN PERFILES p
        ON r.id_perfil = p.id_perfil
    JOIN USUARIOS u
        ON p.id_usuario = u.id_usuario
    JOIN CONTENIDO c
        ON r.id_contenido = c.id_contenido
    WHERE u.ciudad = '&ciudad'
    GROUP BY u.ciudad, c.titulo
    ORDER BY total_reproducciones DESC
)
WHERE ROWNUM <= 10;

-- ------------------------------------------------------------
-- B) Ingresos por plan según mes y año
-- ------------------------------------------------------------

DEFINE mes = 1;
DEFINE anio = 2026;

SELECT
    pl.nombre AS plan,
    SUM(pa.monto) AS ingresos
FROM PAGOS pa
JOIN USUARIOS u
    ON pa.id_usuario = u.id_usuario
JOIN PLANES pl
    ON u.id_plan = pl.id_plan
WHERE EXTRACT(MONTH FROM pa.fecha_pago) = &mes
AND EXTRACT(YEAR FROM pa.fecha_pago) = &anio
AND pa.estado_pago = 'exitoso'
GROUP BY pl.nombre
ORDER BY ingresos DESC;

-- ------------------------------------------------------------
-- C) Calificación promedio por categoría según género
-- ------------------------------------------------------------

DEFINE genero = 'Accion';

SELECT
    cat.nombre AS categoria,
    ROUND(AVG(cal.estrellas),2) AS promedio_calificacion
FROM CALIFICACIONES cal
JOIN CONTENIDO c
    ON cal.id_contenido = c.id_contenido
JOIN CATEGORIAS cat
    ON c.id_categoria = cat.id_categoria
JOIN CONTENIDO_GENERO cg
    ON c.id_contenido = cg.id_contenido
JOIN GENEROS g
    ON cg.id_genero = g.id_genero
WHERE g.nombre = '&genero'
GROUP BY cat.nombre;

-- ============================================================
-- 3.1.2 PIVOT Y UNPIVOT
-- ============================================================

-- ------------------------------------------------------------
-- A) PIVOT usuarios activos por ciudad y plan
-- ------------------------------------------------------------

SELECT *
FROM (
    SELECT
        u.ciudad,
        pl.nombre AS plan
    FROM USUARIOS u
    JOIN PLANES pl
        ON u.id_plan = pl.id_plan
    WHERE u.estado_cuenta = 'activa'
)
PIVOT (
    COUNT(plan)
    FOR plan IN (
        'Basico' AS basico,
        'Estandar' AS estandar,
        'Premium' AS premium
    )
);

-- ------------------------------------------------------------
-- B) PIVOT reproducciones por categoría y dispositivo
-- ------------------------------------------------------------

SELECT *
FROM (
    SELECT
        cat.nombre AS categoria,
        r.dispositivo
    FROM REPRODUCCIONES r
    JOIN CONTENIDO c
        ON r.id_contenido = c.id_contenido
    JOIN CATEGORIAS cat
        ON c.id_categoria = cat.id_categoria
)
PIVOT (
    COUNT(dispositivo)
    FOR dispositivo IN (
        'celular' AS celular,
        'tablet' AS tablet,
        'TV' AS tv,
        'computador' AS computador
    )
);

-- ------------------------------------------------------------
-- C) UNPIVOT usuarios por plan
-- ------------------------------------------------------------

SELECT *
FROM (
    SELECT
        ciudad,
        basico,
        estandar,
        premium
    FROM (
        SELECT
            u.ciudad,
            pl.nombre AS plan
        FROM USUARIOS u
        JOIN PLANES pl
            ON u.id_plan = pl.id_plan
    )
    PIVOT (
        COUNT(plan)
        FOR plan IN (
            'Basico' AS basico,
            'Estandar' AS estandar,
            'Premium' AS premium
        )
    )
)
UNPIVOT (
    cantidad
    FOR plan IN (
        basico,
        estandar,
        premium
    )
);

-- ------------------------------------------------------------
-- D) UNPIVOT meses en filas
-- ------------------------------------------------------------

WITH ingresos AS (

    SELECT
        SUM(CASE WHEN EXTRACT(MONTH FROM fecha_pago) = 1 THEN monto ELSE 0 END) AS enero,
        SUM(CASE WHEN EXTRACT(MONTH FROM fecha_pago) = 2 THEN monto ELSE 0 END) AS febrero,
        SUM(CASE WHEN EXTRACT(MONTH FROM fecha_pago) = 3 THEN monto ELSE 0 END) AS marzo,
        SUM(CASE WHEN EXTRACT(MONTH FROM fecha_pago) = 4 THEN monto ELSE 0 END) AS abril
    FROM PAGOS
    WHERE estado_pago = 'exitoso'

)

SELECT *
FROM ingresos
UNPIVOT (
    total
    FOR mes IN (
        enero,
        febrero,
        marzo,
        abril
    )
);

-- ============================================================
-- 3.1.3 FUNCIONES AVANZADAS GROUP BY
-- ============================================================

-- ------------------------------------------------------------
-- A) ROLLUP ingresos por ciudad y plan
-- ------------------------------------------------------------

SELECT
    NVL(u.ciudad, 'TOTAL GENERAL') AS ciudad,
    NVL(pl.nombre, 'SUBTOTAL') AS plan,
    SUM(pa.monto) AS ingresos
FROM PAGOS pa
JOIN USUARIOS u
    ON pa.id_usuario = u.id_usuario
JOIN PLANES pl
    ON u.id_plan = pl.id_plan
WHERE pa.estado_pago = 'exitoso'
GROUP BY ROLLUP(u.ciudad, pl.nombre);

-- ------------------------------------------------------------
-- B) CUBE reproducciones por categoría y dispositivo
-- ------------------------------------------------------------

SELECT
    cat.nombre AS categoria,
    r.dispositivo,
    COUNT(*) AS total
FROM REPRODUCCIONES r
JOIN CONTENIDO c
    ON r.id_contenido = c.id_contenido
JOIN CATEGORIAS cat
    ON c.id_categoria = cat.id_categoria
GROUP BY CUBE(cat.nombre, r.dispositivo);

-- ------------------------------------------------------------
-- C) GROUPING() con etiquetas legibles
-- ------------------------------------------------------------

SELECT
    CASE
        WHEN GROUPING(u.ciudad)=1 THEN 'TOTAL GENERAL'
        ELSE u.ciudad
    END AS ciudad,

    CASE
        WHEN GROUPING(pl.nombre)=1 THEN 'SUBTOTAL'
        ELSE pl.nombre
    END AS plan,

    SUM(pa.monto) AS ingresos

FROM PAGOS pa
JOIN USUARIOS u
    ON pa.id_usuario = u.id_usuario
JOIN PLANES pl
    ON u.id_plan = pl.id_plan

GROUP BY ROLLUP(u.ciudad, pl.nombre);

-- ------------------------------------------------------------
-- D) GROUPING SETS
-- ------------------------------------------------------------

SELECT
    cat.nombre AS categoria,
    u.ciudad,
    COUNT(*) AS total
FROM REPRODUCCIONES r
JOIN PERFILES p
    ON r.id_perfil = p.id_perfil
JOIN USUARIOS u
    ON p.id_usuario = u.id_usuario
JOIN CONTENIDO c
    ON r.id_contenido = c.id_contenido
JOIN CATEGORIAS cat
    ON c.id_categoria = cat.id_categoria

GROUP BY GROUPING SETS (
    (cat.nombre),
    (u.ciudad)
);

-- ============================================================
-- 3.1.4 VISTAS MATERIALIZADAS
-- ============================================================

-- ------------------------------------------------------------
-- A) Vista materializada contenido popular
-- ------------------------------------------------------------

CREATE MATERIALIZED VIEW MV_CONTENIDO_POPULAR
BUILD IMMEDIATE
REFRESH COMPLETE
AS
SELECT
    c.id_contenido,
    c.titulo,
    COUNT(r.id_reproduccion) AS total_reproducciones,
    ROUND(AVG(cal.estrellas),2) AS promedio_calificacion
FROM CONTENIDO c
LEFT JOIN REPRODUCCIONES r
    ON c.id_contenido = r.id_contenido
LEFT JOIN CALIFICACIONES cal
    ON c.id_contenido = cal.id_contenido
GROUP BY c.id_contenido, c.titulo;

-- ------------------------------------------------------------
-- B) Vista materializada ingresos mensuales
-- ------------------------------------------------------------

CREATE MATERIALIZED VIEW MV_INGRESOS_MENSUALES
BUILD IMMEDIATE
REFRESH COMPLETE
AS
SELECT
    u.ciudad,
    pl.nombre AS plan,
    EXTRACT(MONTH FROM pa.fecha_pago) AS mes,
    EXTRACT(YEAR FROM pa.fecha_pago) AS anio,
    SUM(pa.monto) AS ingresos
FROM PAGOS pa
JOIN USUARIOS u
    ON pa.id_usuario = u.id_usuario
JOIN PLANES pl
    ON u.id_plan = pl.id_plan
WHERE pa.estado_pago = 'exitoso'
GROUP BY
    u.ciudad,
    pl.nombre,
    EXTRACT(MONTH FROM pa.fecha_pago),
    EXTRACT(YEAR FROM pa.fecha_pago);

-- ============================================================
-- 3.1.5 FRAGMENTACION DE TABLAS
-- ============================================================

-- ------------------------------------------------------------
-- TABLESPACES
-- ------------------------------------------------------------

CREATE TABLESPACE ts_rep_2025
DATAFILE 'ts_rep_2025.dbf'
SIZE 50M;

CREATE TABLESPACE ts_rep_2026
DATAFILE 'ts_rep_2026.dbf'
SIZE 50M;

-- ------------------------------------------------------------
-- TABLA PARTICIONADA
-- ------------------------------------------------------------

CREATE TABLE REPRODUCCIONES_FRAGMENTADA (

    id_reproduccion NUMBER(10),
    id_perfil NUMBER(10),
    id_contenido NUMBER(10),
    id_episodio NUMBER(10),
    fecha_hora_inicio DATE,
    fecha_hora_fin DATE,
    dispositivo VARCHAR2(20),
    porcentaje_avance NUMBER(5,2)

)
PARTITION BY RANGE (fecha_hora_inicio) (

    PARTITION rep_2025
    VALUES LESS THAN (TO_DATE('2026-01-01','YYYY-MM-DD'))
    TABLESPACE ts_rep_2025,

    PARTITION rep_2026
    VALUES LESS THAN (TO_DATE('2027-01-01','YYYY-MM-DD'))
    TABLESPACE ts_rep_2026
);

-- ------------------------------------------------------------
-- JUSTIFICACION
-- ------------------------------------------------------------

/*
La tabla REPRODUCCIONES se fragmentó por rango de fechas
debido a que las consultas históricas y recientes suelen
realizarse separadamente.

Esto permite:

- Mejor rendimiento en consultas por año.
- Mejor administración del almacenamiento.
- Separación física de datos históricos y actuales.
- Optimización de mantenimiento y respaldos.
*/