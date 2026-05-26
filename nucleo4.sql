-- ============================================================
-- 3.4 NUCLEO 4: INDICES
-- ============================================================

-- ============================================================
-- 3.4.1 CREACION DE INDICES
-- ============================================================

-- ------------------------------------------------------------
-- A) INDICE EN REPRODUCCIONES(id_perfil, fecha_hora_inicio)
-- ------------------------------------------------------------

--CREATE INDEX IDX_REP_PERFIL_FECHA
--ON REPRODUCCIONES(id_perfil, fecha_hora_inicio);

-- JUSTIFICACION:
-- Este indice mejora las consultas del historial de reproduccion
-- de un perfil especifico ordenadas por fecha.
-- Es util para mostrar el historial reciente del usuario.
-- (SE DEJÓ DOCUMENTADA PARA PODER USARSE AL FINAL EN EL ANÁLISIS DE RENDIMIENTO)



-- ============================================================
-- B) INDICE EN USUARIOS(email)
-- ============================================================

-- El indice sobre email ya existe automaticamente
-- porque la columna tiene una restriccion UNIQUE.

-- CONSTRAINT uq_usr_email UNIQUE (email)

-- JUSTIFICACION:
-- El email se utiliza en autenticacion y validacion
-- de usuarios duplicados, por lo que Oracle crea
-- automaticamente un indice unico para optimizar
-- estas consultas.


-- ------------------------------------------------------------
-- C) INDICE EN CONTENIDO(id_categoria, anio_lanzamiento)
-- ------------------------------------------------------------

CREATE INDEX IDX_CONT_CATEGORIA_ANIO
ON CONTENIDO(id_categoria, anio_lanzamiento);

-- JUSTIFICACION:
-- Este indice optimiza consultas que filtran contenido por categoria
-- y año de lanzamiento, por ejemplo peliculas recientes o series
-- antiguas dentro de una categoria especifica.



-- ------------------------------------------------------------
-- D) INDICE ADICIONAL
-- ------------------------------------------------------------

CREATE INDEX IDX_CALIFICACIONES_CONTENIDO
ON CALIFICACIONES(id_contenido);

-- JUSTIFICACION:
-- Este indice mejora consultas frecuentes relacionadas con
-- calificaciones de contenido, como promedios de estrellas,
-- rankings y reportes de contenidos mejor valorados.



-- ============================================================
-- 3.4.2 ANALISIS DE RENDIMIENTO
-- ============================================================

-- ------------------------------------------------------------
-- CONSULTA PESADA SIN INDICE
-- ------------------------------------------------------------

EXPLAIN PLAN FOR

SELECT
    r.id_perfil,
    COUNT(*) AS total_reproducciones
FROM REPRODUCCIONES r
WHERE r.id_perfil = 10
AND r.fecha_hora_inicio BETWEEN
    TO_DATE('2026-01-01','YYYY-MM-DD')
    AND
    TO_DATE('2026-12-31','YYYY-MM-DD')
GROUP BY r.id_perfil;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);



-- ============================================================
-- CREAR INDICE
-- ============================================================

CREATE INDEX IDX_REP_PERFIL_FECHA2
ON REPRODUCCIONES(id_perfil, fecha_hora_inicio);



-- ------------------------------------------------------------
-- MISMA CONSULTA DESPUES DEL INDICE
-- ------------------------------------------------------------

EXPLAIN PLAN FOR

SELECT
    r.id_perfil,
    COUNT(*) AS total_reproducciones
FROM REPRODUCCIONES r
WHERE r.id_perfil = 10
AND r.fecha_hora_inicio BETWEEN
    TO_DATE('2026-01-01','YYYY-MM-DD')
    AND
    TO_DATE('2026-12-31','YYYY-MM-DD')
GROUP BY r.id_perfil;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY());



-- ============================================================
-- ANALISIS
-- ============================================================

-- Antes del indice:
-- Oracle realiza FULL TABLE SCAN sobre REPRODUCCIONES,
-- recorriendo todas las filas de la tabla.

-- Despues del indice:
-- Oracle utiliza INDEX RANGE SCAN sobre el indice creado,
-- reduciendo el costo de acceso y mejorando el tiempo
-- de respuesta de la consulta.

-- IMPORTANTE:
-- Tomar capturas de pantalla del EXPLAIN PLAN antes y despues
-- para incluirlas en el informe del taller.