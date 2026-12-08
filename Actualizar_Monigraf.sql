USE Monigraf;
GO

-- Agrega el campo destinatario sin afectar los datos actuales.
IF COL_LENGTH('dbo.Cotizaciones','DirigidoA') IS NULL
    ALTER TABLE dbo.Cotizaciones ADD DirigidoA NVARCHAR(180) NULL;
GO

-- Reemplaza el CHECK anterior por los tres estados acordados.
DECLARE @CheckName sysname;
SELECT TOP 1 @CheckName = cc.name
FROM sys.check_constraints cc
WHERE cc.parent_object_id = OBJECT_ID('dbo.Cotizaciones')
  AND cc.definition LIKE '%Estado%';
IF @CheckName IS NOT NULL
    EXEC('ALTER TABLE dbo.Cotizaciones DROP CONSTRAINT ' + QUOTENAME(@CheckName));
GO

UPDATE dbo.Cotizaciones
SET Estado = CASE
    WHEN Estado = 'Modificada' OR Estado = 'Cambios solicitados' THEN 'Modificada'
    WHEN Estado = 'Aprobada' THEN 'Aprobada'
    ELSE 'Enviada' END
WHERE Estado NOT IN ('Enviada','Modificada','Aprobada');
GO

ALTER TABLE dbo.Cotizaciones ADD CONSTRAINT CK_Cotizaciones_Estado
    CHECK (Estado IN ('Enviada','Modificada','Aprobada'));
GO
