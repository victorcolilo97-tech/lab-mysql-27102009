-- =============================================================================
-- Grupo B — Índice composto + EXPLAIN
-- Victor Nicolau Neto | matrícula 27102009
-- Schema: lab_27102009
--
-- IMPORTANTE: execute na ordem e tire screenshot em cada passo marcado.
-- Rode este arquivo SOMENTE após migration_lab_27102009.sql
-- =============================================================================

USE lab_27102009;

-- ============================================================
-- PASSO 1: EXPLAIN ANTES do índice (TIRE SCREENSHOT AQUI)
-- Esperado: type=ALL, key=NULL
-- ============================================================

EXPLAIN
SELECT id, especialidade
FROM consultas
WHERE paciente_id = 1
  AND data_consulta >= '2025-01-01';

-- ============================================================
-- PASSO 2: Remover índice anterior (descomente apenas se reexecutar)
-- ============================================================

-- DROP INDEX idx_consultas_paciente_data ON consultas;

-- ============================================================
-- PASSO 3: Criar índice composto (ordem alinhada ao WHERE)
-- ============================================================

CREATE INDEX idx_consultas_paciente_data
ON consultas (paciente_id, data_consulta);

SHOW INDEX FROM consultas WHERE Key_name = 'idx_consultas_paciente_data';

-- ============================================================
-- PASSO 4: EXPLAIN DEPOIS do índice (TIRE SCREENSHOT AQUI)
-- Esperado: key=idx_consultas_paciente_data
-- ============================================================

EXPLAIN
SELECT id, especialidade
FROM consultas
WHERE paciente_id = 1
  AND data_consulta >= '2025-01-01';
