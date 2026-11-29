\set ON_ERROR_STOP on
\pset pager off

-- Prepara en memoria la misma muestra exportada a RelaX para coincidencia 1:1
CREATE TEMP TABLE m_expediente AS
SELECT DISTINCT ON (id_alerta) * FROM expediente ORDER BY id_alerta, num_expediente LIMIT 12;

CREATE TEMP TABLE m_alerta AS
SELECT * FROM alerta WHERE id_alerta IN (SELECT id_alerta FROM m_expediente) ORDER BY id_alerta;

CREATE TEMP TABLE m_transaccion AS
SELECT * FROM transaccion WHERE id_transaccion IN (SELECT id_transaccion FROM m_alerta) ORDER BY id_transaccion;

CREATE TEMP TABLE m_cuenta_bancaria AS
SELECT * FROM cuenta_bancaria
WHERE numero_cuenta IN (SELECT cuenta_origen FROM m_transaccion UNION SELECT cuenta_destino FROM m_transaccion)
ORDER BY numero_cuenta;

CREATE TEMP TABLE m_operacion_vulnerable AS
SELECT DISTINCT ON (id_bien) * FROM operacion_vulnerable ORDER BY id_bien, id_operacion LIMIT 12;

CREATE TEMP TABLE m_bien AS
SELECT * FROM bien WHERE id_bien IN (SELECT id_bien FROM m_operacion_vulnerable) ORDER BY id_bien;

CREATE TEMP TABLE m_reporte_uif AS
SELECT * FROM reporte_uif ORDER BY id_reporte LIMIT 12;

CREATE TEMP TABLE m_desglose AS
SELECT * FROM desglose WHERE id_reporte IN (SELECT id_reporte FROM m_reporte_uif)
ORDER BY id_reporte, numero_renglon LIMIT 25;

CREATE TEMP TABLE m_entidad_reportante AS
SELECT * FROM entidad_reportante
WHERE id_notario IN (SELECT id_notario FROM m_operacion_vulnerable UNION SELECT id_notario FROM m_reporte_uif)
ORDER BY id_notario;

CREATE TEMP TABLE m_rfcs_usados AS
SELECT rfc FROM m_cuenta_bancaria WHERE rfc IS NOT NULL
UNION
SELECT rfc FROM m_operacion_vulnerable WHERE rfc IS NOT NULL;

CREATE TEMP TABLE m_persona_fisica AS
SELECT * FROM persona_fisica
ORDER BY (CASE WHEN rfc IN (SELECT rfc FROM m_rfcs_usados) THEN 0 ELSE 1 END), rfc LIMIT 20;

CREATE TEMP TABLE m_persona_moral AS
SELECT * FROM persona_moral
ORDER BY (CASE WHEN rfc IN (SELECT rfc FROM m_rfcs_usados) THEN 0 ELSE 1 END), rfc LIMIT 20;

\echo '======================================================================'
\echo 'CONSULTA 1 (Seleccion)'
\echo 'Pregunta: Que transacciones de la muestra superan un monto de 10,000?'
\echo 'Algebra : sigma monto > 10000 (transaccion)'
\echo '======================================================================'
SELECT * FROM m_transaccion WHERE monto > 10000;

\echo '======================================================================'
\echo 'CONSULTA 2 (Proyeccion)'
\echo 'Pregunta: Cuales son los numeros de cuenta y saldos registrados?'
\echo 'Algebra : pi numero_cuenta, saldo (cuenta_bancaria)'
\echo '======================================================================'
SELECT DISTINCT numero_cuenta, saldo FROM m_cuenta_bancaria;

\echo '======================================================================'
\echo 'CONSULTA 3 (Composicion seleccion + proyeccion)'
\echo 'Pregunta: RFC y nombre de personas fisicas con ingresos mayores a 30,000?'
\echo 'Algebra : PF_Altas = sigma ingresos > 30000 (persona_fisica); pi rfc, nombre (PF_Altas)'
\echo '======================================================================'
SELECT DISTINCT rfc, nombre FROM m_persona_fisica WHERE ingresos > 30000;

\echo '======================================================================'
\echo 'CONSULTA 4 (Union)'
\echo 'Pregunta: Padron unificado de RFCs y titulares de personas fisicas y morales?'
\echo 'Algebra : pi rfc, nombre->titular (persona_fisica) U pi rfc, razon_social->titular (persona_moral)'
\echo '======================================================================'
SELECT rfc, nombre AS titular FROM m_persona_fisica
UNION
SELECT rfc, razon_social AS titular FROM m_persona_moral;

\echo '======================================================================'
\echo 'CONSULTA 5 (Diferencia)'
\echo 'Pregunta: Notarios con reportes UIF pero sin operaciones vulnerables?'
\echo 'Algebra : pi id_notario (reporte_uif) - pi id_notario (operacion_vulnerable)'
\echo '======================================================================'
SELECT id_notario FROM m_reporte_uif
EXCEPT
SELECT id_notario FROM m_operacion_vulnerable;

\echo '======================================================================'
\echo 'CONSULTA 6 (Interseccion)'
\echo 'Pregunta: Entidades reportantes que coinciden con reportes UIF emitidos?'
\echo 'Algebra : pi id_notario (entidad_reportante) ∩ pi id_notario (reporte_uif)'
\echo '======================================================================'
SELECT id_notario FROM m_entidad_reportante
INTERSECT
SELECT id_notario FROM m_reporte_uif;

\echo '======================================================================'
\echo 'CONSULTA 7 (Producto cartesiano)'
\echo 'Pregunta: Todas las combinaciones entre expedientes y alertas sin enlace?'
\echo 'Algebra : expediente x alerta'
\echo '======================================================================'
SELECT * FROM m_expediente CROSS JOIN m_alerta;

\echo '======================================================================'
\echo 'CONSULTA 8 (Reunion natural)'
\echo 'Pregunta: Expedientes que corresponden a cada alerta y su nivel de riesgo?'
\echo 'Algebra : pi num_expediente, fiscal_asignado, id_alerta, nivel_riesgo (expediente |x| alerta)'
\echo '======================================================================'
SELECT DISTINCT num_expediente, fiscal_asignado, id_alerta, nivel_riesgo
FROM m_expediente NATURAL JOIN m_alerta;

\echo '======================================================================'
\echo 'CONSULTA 9 (Reunion theta)'
\echo 'Pregunta: Transacciones por cuenta de origen junto con RFC y saldo?'
\echo 'Algebra : pi id_transaccion, cuenta_origen, rfc, monto, saldo (transaccion |x|_{cuenta_origen=numero_cuenta} cuenta_bancaria)'
\echo '======================================================================'
SELECT DISTINCT t.id_transaccion, t.cuenta_origen, c.rfc, t.monto, c.saldo
FROM m_transaccion t
JOIN m_cuenta_bancaria c ON t.cuenta_origen = c.numero_cuenta;

\echo '======================================================================'
\echo 'CONSULTA 10 (Reunion externa izquierda)'
\echo 'Pregunta: Entidades reportantes y sus reportes UIF, conservando entidades sin reportes?'
\echo 'Algebra : pi id_notario, nombre_institucion, id_reporte, monto_total (entidad_reportante =|x| reporte_uif)'
\echo '======================================================================'
SELECT DISTINCT e.id_notario, e.nombre_institucion, r.id_reporte, r.monto_total
FROM m_entidad_reportante e
LEFT JOIN m_reporte_uif r ON e.id_notario = r.id_notario;

\echo '======================================================================'
\echo 'CONSULTA 11 (Agregacion y agrupacion 1)'
\echo 'Pregunta: Renglones de desglose y monto acumulado por reporte UIF?'
\echo 'Algebra : gamma id_reporte; count(numero_renglon)->total_renglones, sum(monto)->monto_acumulado (desglose)'
\echo '======================================================================'
SELECT id_reporte, COUNT(numero_renglon) AS total_renglones, SUM(monto) AS monto_acumulado
FROM m_desglose
GROUP BY id_reporte;

\echo '======================================================================'
\echo 'CONSULTA 12 (Agregacion y agrupacion 2)'
\echo 'Pregunta: Cantidad de bienes y valor comercial promedio por tipo de bien?'
\echo 'Algebra : gamma tipo_bien; count(id_bien)->cantidad_bienes, avg(valor_comercial)->valor_promedio (bien)'
\echo '======================================================================'
SELECT tipo_bien, COUNT(id_bien) AS cantidad_bienes, AVG(valor_comercial) AS valor_promedio
FROM m_bien
GROUP BY tipo_bien;

\echo '======================================================================'
\echo 'CONSULTA 13 (Division)'
\echo 'Pregunta: Reportes UIF con desglose en TODAS las divisas de la muestra?'
\echo 'Algebra : pi id_reporte, divisa (desglose) / pi divisa (desglose)'
\echo '======================================================================'
SELECT DISTINCT d1.id_reporte
FROM m_desglose d1
WHERE NOT EXISTS (
    SELECT d2.divisa
    FROM m_desglose d2
    WHERE NOT EXISTS (
        SELECT 1
        FROM m_desglose d3
        WHERE d3.id_reporte = d1.id_reporte
          AND d3.divisa = d2.divisa
    )
);