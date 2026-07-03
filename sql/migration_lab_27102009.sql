-- =============================================================================
-- Migration MediCore — Atividade Vercel
-- Victor Nicolau Neto | matrícula 27102009
-- Schema: lab_27102009
--
-- Como executar no MySQL Workbench (lab da universidade):
--   1. Conecte ao host do laboratório (não use localhost se for remoto)
--   2. Abra este arquivo inteiro
--   3. Execute com Ctrl+Shift+Enter (script completo)
--
-- Ordem após esta migration:
--   - Testar CALL sp_contar_consultas(...) e tirar screenshot
--   - Executar sql/grupo_b_indice_explain.sql (EXPLAIN antes → índice → depois)
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS lab_27102009;
USE lab_27102009;

-- -----------------------------------------------------------------------------
-- Limpeza (ordem respeita FKs)
-- -----------------------------------------------------------------------------

DROP PROCEDURE IF EXISTS sp_contar_consultas;

DROP TABLE IF EXISTS prontuarios;
DROP TABLE IF EXISTS auditoria;
DROP TABLE IF EXISTS consultas;
DROP TABLE IF EXISTS pacientes;

-- -----------------------------------------------------------------------------
-- Tabelas
-- -----------------------------------------------------------------------------

CREATE TABLE pacientes (
    id INT PRIMARY KEY AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    cpf VARCHAR(14) NOT NULL,
    data_nasc DATE NOT NULL
);

CREATE TABLE consultas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    paciente_id INT NOT NULL,
    data_consulta DATE NOT NULL,
    especialidade VARCHAR(80) NOT NULL,
    CONSTRAINT fk_consultas_paciente
        FOREIGN KEY (paciente_id) REFERENCES pacientes(id)
);

CREATE TABLE prontuarios (
    id INT PRIMARY KEY AUTO_INCREMENT,
    consulta_id INT NOT NULL,
    observacao TEXT,
    CONSTRAINT fk_prontuarios_consulta
        FOREIGN KEY (consulta_id) REFERENCES consultas(id)
);

CREATE TABLE auditoria (
    id INT PRIMARY KEY AUTO_INCREMENT,
    tabela VARCHAR(50),
    operacao VARCHAR(20),
    registro_id INT,
    usuario VARCHAR(50),
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- Dados fictícios (mínimo: 5 pacientes, 10 consultas)
-- -----------------------------------------------------------------------------

INSERT INTO pacientes (nome, cpf, data_nasc) VALUES
('Ana Silva',      '111.111.111-11', '1990-05-10'),
('Bruno Costa',    '222.222.222-22', '1985-08-20'),
('Carla Souza',    '333.333.333-33', '1992-01-15'),
('Daniel Lima',    '444.444.444-44', '1988-11-30'),
('Eva Mendes',     '555.555.555-55', '1995-03-22');

INSERT INTO consultas (paciente_id, data_consulta, especialidade) VALUES
(1, '2025-03-10', 'Cardiologia'),
(1, '2025-06-15', 'Clinica Geral'),
(1, '2024-09-01', 'Dermatologia'),
(2, '2025-01-20', 'Dermatologia'),
(2, '2024-11-05', 'Ortopedia'),
(3, '2025-08-01', 'Pediatria'),
(3, '2025-02-14', 'Ginecologia'),
(4, '2025-04-22', 'Neurologia'),
(4, '2024-12-10', 'Clinica Geral'),
(5, '2025-07-03', 'Oftalmologia'),
(5, '2025-11-18', 'Endocrinologia');

INSERT INTO prontuarios (consulta_id, observacao) VALUES
(1, 'Pressao arterial dentro da normalidade.'),
(4, 'Lesao cutanea em acompanhamento.'),
(7, 'Vacinas em dia. Sem queixas.');

-- -----------------------------------------------------------------------------
-- Grupo A — Procedure com cursor (contagem de consultas em 2025)
-- -----------------------------------------------------------------------------

DELIMITER //

CREATE PROCEDURE sp_contar_consultas(IN p_paciente_id INT)
BEGIN
    DECLARE v_paciente_id INT;
    DECLARE v_nome VARCHAR(100);
    DECLARE v_consulta_id INT;
    DECLARE v_data_consulta DATE;
    DECLARE v_total INT DEFAULT 0;
    DECLARE v_done INT DEFAULT 0;

    DECLARE cur_pacientes CURSOR FOR
        SELECT id, nome
        FROM pacientes
        WHERE id = p_paciente_id;

    DECLARE cur_consultas CURSOR FOR
        SELECT id, data_consulta
        FROM consultas
        WHERE paciente_id = v_paciente_id
          AND YEAR(data_consulta) = 2025
        ORDER BY data_consulta;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    OPEN cur_pacientes;

    FETCH cur_pacientes INTO v_paciente_id, v_nome;
    IF v_done = 1 THEN
        CLOSE cur_pacientes;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Paciente inexistente';
    END IF;

    CLOSE cur_pacientes;
    SET v_done = 0;

    OPEN cur_consultas;

    loop_consultas: LOOP
        FETCH cur_consultas INTO v_consulta_id, v_data_consulta;
        IF v_done = 1 THEN
            LEAVE loop_consultas;
        END IF;
        SET v_total = v_total + 1;
    END LOOP;

    CLOSE cur_consultas;

    SELECT
        v_paciente_id AS paciente_id,
        v_nome AS nome,
        v_total AS consultas_2025;
END //

DELIMITER ;

-- -----------------------------------------------------------------------------
-- Testes rápidos (opcional — comente se quiser rodar só a migration)
-- -----------------------------------------------------------------------------

CALL sp_contar_consultas(1);
CALL sp_contar_consultas(5);

-- Deve falhar com SIGNAL (bom para screenshot de erro):
-- CALL sp_contar_consultas(99999);

-- -----------------------------------------------------------------------------
-- Verificação pós-migration
-- -----------------------------------------------------------------------------

SELECT 'pacientes' AS tabela, COUNT(*) AS total FROM pacientes
UNION ALL
SELECT 'consultas', COUNT(*) FROM consultas
UNION ALL
SELECT 'prontuarios', COUNT(*) FROM prontuarios
UNION ALL
SELECT 'auditoria', COUNT(*) FROM auditoria;

SHOW TABLES;

SELECT
    p.id,
    p.nome,
    COUNT(c.id) AS total_consultas,
    SUM(YEAR(c.data_consulta) = 2025) AS consultas_2025
FROM pacientes p
LEFT JOIN consultas c ON c.paciente_id = p.id
GROUP BY p.id, p.nome
ORDER BY p.id;

SHOW PROCEDURE STATUS WHERE Db = 'lab_27102009' AND Name = 'sp_contar_consultas';
