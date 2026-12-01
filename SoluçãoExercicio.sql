-- Nome: Pedro Martins Veloso Júnior    081250035

USE db_biblioteca

-- 2.1 TABELA BIB_ItemEmprestimo
-- INSTEAD OF INSERT
CREATE OR ALTER TRIGGER trg_bibitememprestimo1 ON BIB_ItemEmprestimo INSTEAD OF INSERT AS
BEGIN
	DECLARE @id_emprestimo INT = (SELECT id_emprestimo FROM inserted)
	DECLARE @id_usuario INT = (SELECT id_usuario FROM BIB_Emprestimo WHERE id_emprestimo = @id_emprestimo)
	DECLARE @id_livro INT = (SELECT id_livro FROM inserted)

	IF @id_emprestimo NOT IN (SELECT id_emprestimo FROM BIB_Emprestimo)
	BEGIN
		print'ID de empréstimo não existe, tente novamente.'
		ROLLBACK TRAN
		RETURN
	END

	if (SELECT status from BIB_Usuario WHERE id_usuario = @id_usuario) != 'ATIVO'
	BEGIN
		print'Usuário inexistente ou com status bloqueado.'
		ROLLBACK TRAN
		RETURN
	END

	if (SELECT exemplares_disp FROM BIB_Livro WHERE id_livro = @id_livro) <= 0
	BEGIN
		print'Não há exemplares disponíveis desse livro.'
		ROLLBACK TRAN
		RETURN
	END

	INSERT INTO BIB_ItemEmprestimo (id_emprestimo, id_livro, data_devolucao_real) SELECT id_emprestimo, id_livro, data_devolucao_real FROM inserted  
	UPDATE BIB_Livro SET BIB_Livro.exemplares_disp = (exemplares_disp - 1) WHERE id_livro = @id_livro 

	if (SELECT exemplares_disp FROM BIB_Livro WHERE id_livro = @id_livro) = 0
	BEGIN
		INSERT INTO BIB_Reserva (id_usuario, id_livro, data_reserva) VALUES (@id_usuario, @id_livro, GETDATE())
	END
END

-- INSTEAD OF UPDATE
CREATE OR ALTER TRIGGER trg_bibitememprestimo2 ON BIB_ItemEmprestimo INSTEAD OF UPDATE AS
BEGIN
	if EXISTS(SELECT 1 FROM inserted i INNER JOIN deleted d ON i.id_item = d.id_item
	WHERE i.id_emprestimo != d.id_emprestimo OR i.id_livro != d.id_livro OR i.data_devolucao_real IS NULL OR d.data_devolucao_real IS NOT NULL)
	BEGIN
		print 'Ocorreu algum erro no UPDATE. Tente novamente. Motivos: tentou alterar algum ID, data_devolucao_real colocaria era NULL ou data_devolucao_real antiga não era NULL.'
		ROLLBACK TRAN
		RETURN
	END

	UPDATE BIB_ItemEmprestimo SET data_devolucao_real = i.data_devolucao_real FROM inserted i INNER JOIN BIB_ItemEmprestimo b ON i.id_item = b.id_item
END

-------------------------------------------------------------------------------------------------------------------------------
-- 2.2 Tabela BIB_Emprestimo
CREATE OR ALTER TRIGGER trg_bibemprestimo ON Bib_Emprestimo INSTEAD OF INSERT AS
BEGIN
	DECLARE @data_emprestimo DATE = (SELECT data_emprestimo FROM inserted)
	DECLARE @data_devolucao_prev DATE = (SELECT data_devolucao_prev FROM inserted)

	if @data_emprestimo != (CAST(GETDATE() AS DATE))
	BEGIN
		print'Data do empréstimo deve sera mesma da data atual.'
		ROLLBACK TRAN
		RETURN
	END

	if @data_emprestimo > @data_devolucao_prev
	BEGIN
		print'Data da devolução não pode ser antes da data de empréstimo. Tente novamente.'
		ROLLBACK TRAN
		RETURN
	END

	INSERT INTO BIB_Emprestimo (id_usuario, data_emprestimo, data_devolucao_prev, status) SELECT id_usuario, data_emprestimo, data_devolucao_prev, status FROM inserted 
END

-------------------------------------------------------------------------------------------------
-- 2.3 Tabela BIB_ItemEmprestimo

CREATE OR ALTER TRIGGER trg_BibItemEmprestimo3 ON BIB_ItemEmprestimo AFTER UPDATE AS
BEGIN
	IF UPDATE (data_devolucao_real)
	BEGIN
		-- aumenta exemplares
		UPDATE b SET b.exemplares_disp = b.exemplares_disp + 1 FROM BIB_Livro b INNER JOIN inserted i ON i.id_livro = b.id_livro INNER JOIN deleted d ON d.id_item = i.id_item

		-- verifica se existe a reserva e muda a mais antiga para atendida caso exista
		if exists (SELECT 1 FROM BIB_Reserva r INNER JOIN inserted i ON r.id_livro = i.id_livro WHERE status = 'ATIVA' AND r.id_livro = i.id_livro)
		BEGIN
			UPDATE BIB_Reserva SET status = 'ATENDIDA' FROM BIB_Reserva r WHERE r.id_reserva =
			(
				SELECT TOP 1 r2.id_reserva
				FROM BIB_Reserva r2
				JOIN inserted i
					ON r2.id_livro = i.id_livro
				WHERE r2.status = 'ATIVA'
				ORDER BY r2.data_reserva
			)
		END
	END
END
-------------------------------------------------------------------------
-- 2.4 TABELA BIB_Livro
CREATE OR ALTER TRIGGER trg_BibLivro ON BIB_Livro FOR INSERT, UPDATE, DELETE AS
BEGIN

	-- verificando se é insert
	if Exists (SELECT * FROM inserted) AND not exists (SELECT * FROM deleted)
	BEGIN
		INSERT INTO BIB_Log VALUES (GETDATE(), CONCAT('Inclusão de livro: ', (SELECT titulo FROM inserted)))
	END

	-- verif se é delete
	if Exists (SELECT * FROM deleted) AND not exists (SELECT * FROM inserted)
	BEGIN
		INSERT INTO BIB_Log VALUES (GETDATE(), CONCAT('Exclusão do livro: ', (SELECT titulo FROM deleted)))
	END

	-- verif se é update
	if Exists (SELECT * FROM inserted) AND exists (SELECT * FROM deleted)
	BEGIN
		INSERT INTO BIB_Log VALUES (GETDATE(), CONCAT('Alteração de livro: ', (SELECT titulo FROM inserted)))		
	END
END
------------------------------------------------------------------------
