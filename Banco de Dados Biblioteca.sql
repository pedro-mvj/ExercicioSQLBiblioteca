-- ============================================================
-- SCRIPT DE CRIAÇÃO DO BANCO DE DADOS - SISTEMA DE BIBLIOTECA
-- Versão T-SQL / SQL Server
-- Disciplina: Banco de Dados II
-- Avaliação N1 - Atividade com Triggers
-- ============================================================

IF DB_ID('db_biblioteca') IS NOT NULL
BEGIN
    ALTER DATABASE db_biblioteca SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE db_biblioteca;
END;
GO

CREATE DATABASE db_biblioteca;
GO

USE db_biblioteca;
GO

-- ------------------------------------------------------------
-- TABELA: BIB_Categoria
-- ------------------------------------------------------------
CREATE TABLE BIB_Categoria (
    id_categoria INT IDENTITY(1,1) PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    descricao VARCHAR(255) NULL
);
GO

-- ------------------------------------------------------------
-- TABELA: BIB_Livro
-- ------------------------------------------------------------
CREATE TABLE BIB_Livro (
    id_livro INT IDENTITY(1,1) PRIMARY KEY,
    titulo VARCHAR(200) NOT NULL,
    autor VARCHAR(150) NOT NULL,
    isbn VARCHAR(20) NOT NULL UNIQUE,
    id_categoria INT NOT NULL,
    total_exemplares INT NOT NULL CONSTRAINT DF_BIB_Livro_total DEFAULT 1,
    exemplares_disp INT NOT NULL CONSTRAINT DF_BIB_Livro_disp DEFAULT 1,
    CONSTRAINT fk_livro_cat FOREIGN KEY (id_categoria)
        REFERENCES BIB_Categoria(id_categoria),
    CONSTRAINT CK_BIB_Livro_total CHECK (total_exemplares >= 0),
    CONSTRAINT CK_BIB_Livro_disp CHECK (exemplares_disp >= 0)
);
GO

-- ------------------------------------------------------------
-- TABELA: BIB_Usuario
-- ------------------------------------------------------------
CREATE TABLE BIB_Usuario (
    id_usuario INT IDENTITY(1,1) PRIMARY KEY,
    nome VARCHAR(150) NOT NULL,
    cpf VARCHAR(14) NOT NULL UNIQUE,
    email VARCHAR(150) NULL,
    data_cadastro DATE NOT NULL,
    status VARCHAR(10) NOT NULL CONSTRAINT DF_BIB_Usuario_status DEFAULT 'ATIVO',
    CONSTRAINT CK_BIB_Usuario_status CHECK (status IN ('ATIVO','BLOQUEADO'))
);
GO

-- ------------------------------------------------------------
-- TABELA: BIB_Emprestimo
-- ------------------------------------------------------------
CREATE TABLE BIB_Emprestimo (
    id_emprestimo INT IDENTITY(1,1) PRIMARY KEY,
    id_usuario INT NOT NULL,
    data_emprestimo DATE NOT NULL,
    data_devolucao_prev DATE NOT NULL,
    status VARCHAR(10) NOT NULL CONSTRAINT DF_BIB_Emprestimo_status DEFAULT 'ABERTO',
    CONSTRAINT fk_emp_usuario FOREIGN KEY (id_usuario)
        REFERENCES BIB_Usuario(id_usuario),
    CONSTRAINT CK_BIB_Emprestimo_status CHECK (status IN ('ABERTO','DEVOLVIDO','ATRASADO'))
);
GO

-- ------------------------------------------------------------
-- TABELA: BIB_ItemEmprestimo
-- ------------------------------------------------------------
CREATE TABLE BIB_ItemEmprestimo (
    id_item INT IDENTITY(1,1) PRIMARY KEY,
    id_emprestimo INT NOT NULL,
    id_livro INT NOT NULL,
    data_devolucao_real DATE NULL,
    CONSTRAINT fk_item_emp FOREIGN KEY (id_emprestimo)
        REFERENCES BIB_Emprestimo(id_emprestimo),
    CONSTRAINT fk_item_livro FOREIGN KEY (id_livro)
        REFERENCES BIB_Livro(id_livro)
);
GO

-- ------------------------------------------------------------
-- TABELA: BIB_Reserva
-- ------------------------------------------------------------
CREATE TABLE BIB_Reserva (
    id_reserva INT IDENTITY(1,1) PRIMARY KEY,
    id_usuario INT NOT NULL,
    id_livro INT NOT NULL,
    data_reserva DATE NOT NULL,
    status VARCHAR(10) NOT NULL CONSTRAINT DF_BIB_Reserva_status DEFAULT 'ATIVA',
    CONSTRAINT fk_res_usuario FOREIGN KEY (id_usuario)
        REFERENCES BIB_Usuario(id_usuario),
    CONSTRAINT fk_res_livro FOREIGN KEY (id_livro)
        REFERENCES BIB_Livro(id_livro),
    CONSTRAINT CK_BIB_Reserva_status CHECK (status IN ('ATIVA','CANCELADA','ATENDIDA'))
);
GO

-- ------------------------------------------------------------
-- TABELA: BIB_Log
-- ------------------------------------------------------------
CREATE TABLE BIB_Log (
    id_log INT IDENTITY(1,1) PRIMARY KEY,
    data_operacao DATETIME NOT NULL,
    descricao VARCHAR(255) NOT NULL
);
GO

-- ============================================================
-- DADOS INICIAIS
-- ============================================================

INSERT INTO BIB_Categoria (nome, descricao) VALUES
    ('Literatura Brasileira', 'Obras de autores nacionais'),
    ('Ciências Exatas',       'Matemática, Física e afins'),
    ('Tecnologia',            'Computação, Engenharia e áreas correlatas'),
    ('Romance',               'Ficção romantica nacional e internacional');
GO

INSERT INTO BIB_Livro (titulo, autor, isbn, id_categoria, total_exemplares, exemplares_disp) VALUES
    ('Dom Casmurro',               'Machado de Assis',    '978-8535909654', 1, 5, 5),
    ('O Cortiço',                  'Aluísio Azevedo',     '978-8572326773', 1, 3, 3),
    ('Cálculo Vol. 1',             'James Stewart',       '978-8522112586', 2, 4, 4),
    ('Algoritmos em C',            'Robert Sedgewick',    '978-8535920680', 3, 2, 2),
    ('Clean Code',                 'Robert C. Martin',    '978-0132350884', 3, 3, 3),
    ('Orgulho e Preconceito',      'Jane Austen',         '978-8544001820', 4, 6, 6);
GO

INSERT INTO BIB_Usuario (nome, cpf, email, data_cadastro, status) VALUES
    ('Ana Paula Souza',   '111.222.333-44', 'ana@email.com',    CAST(GETDATE() AS DATE), 'ATIVO'),
    ('Carlos Mendes',     '555.666.777-88', 'carlos@email.com', CAST(GETDATE() AS DATE), 'ATIVO'),
    ('Fernanda Lima',     '999.000.111-22', 'fer@email.com',    CAST(GETDATE() AS DATE), 'ATIVO'),
    ('Roberto Costa',     '333.444.555-66', 'rob@email.com',    CAST(GETDATE() AS DATE), 'BLOQUEADO');