
/* ============================================================
    MONIGRAF EIRL - Base de datos SQL Server
   Ejecutar en SQL Server Management Studio (SSMS).
   ============================================================ */
IF DB_ID(N'Monigraf') IS NULL
    CREATE DATABASE Monigraf;
GO
USE Monigraf;
GO

/* Ejecutar una sola vez en una base nueva. Este script no elimina tablas ni datos existentes. */
IF OBJECT_ID('dbo.Usuarios','U') IS NULL
CREATE TABLE dbo.Usuarios(
    UsuarioId INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(120) NOT NULL,
    Correo NVARCHAR(160) NOT NULL UNIQUE,
    PasswordHash NVARCHAR(500) NOT NULL,
    Rol NVARCHAR(30) NOT NULL CONSTRAINT CK_Usuarios_Rol CHECK(Rol IN ('Administrador','Cotizador')),
    Activo BIT NOT NULL CONSTRAINT DF_Usuarios_Activo DEFAULT 1,
    FechaRegistro DATETIME2 NOT NULL CONSTRAINT DF_Usuarios_Fecha DEFAULT SYSDATETIME()
);

IF OBJECT_ID('dbo.Clientes','U') IS NULL
CREATE TABLE dbo.Clientes(
    ClienteId INT IDENTITY(1,1) PRIMARY KEY,
    RazonSocial NVARCHAR(180) NOT NULL,
    Ruc NVARCHAR(11) NULL,
    Contacto NVARCHAR(120) NULL,
    Correo NVARCHAR(160) NULL,
    Telefono NVARCHAR(30) NULL,
    Direccion NVARCHAR(250) NULL,
    Activo BIT NOT NULL CONSTRAINT DF_Clientes_Activo DEFAULT 1,
    FechaRegistro DATETIME2 NOT NULL CONSTRAINT DF_Clientes_Fecha DEFAULT SYSDATETIME()
);
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='UX_Clientes_Ruc' AND object_id=OBJECT_ID('dbo.Clientes'))
    CREATE UNIQUE INDEX UX_Clientes_Ruc ON dbo.Clientes(Ruc) WHERE Ruc IS NOT NULL AND Ruc <> '';

IF OBJECT_ID('dbo.Cotizaciones','U') IS NULL
CREATE TABLE dbo.Cotizaciones(
    CotizacionId INT IDENTITY(1,1) PRIMARY KEY,
    Numero NVARCHAR(25) NOT NULL UNIQUE,
    ClienteId INT NOT NULL FOREIGN KEY REFERENCES dbo.Clientes(ClienteId),
    FechaEmision DATE NOT NULL,
    ValidezDias INT NOT NULL DEFAULT 15,
    IncluyeIgv BIT NOT NULL DEFAULT 0,
    PorcentajeIgv DECIMAL(5,2) NOT NULL DEFAULT 18.00,
    FormaPago NVARCHAR(100) NULL,
    TiempoEntrega NVARCHAR(180) NULL,
    DirigidoA NVARCHAR(180) NULL,
    Observaciones NVARCHAR(1000) NULL,
    Estado NVARCHAR(30) NOT NULL DEFAULT 'Enviada'
      CHECK(Estado IN ('Enviada','Modificada','Aprobada')),
    OrdenCompra NVARCHAR(80) NULL,
    FechaOrdenCompra DATE NULL,
    UsuarioId INT NOT NULL FOREIGN KEY REFERENCES dbo.Usuarios(UsuarioId),
    Subtotal DECIMAL(12,2) NOT NULL DEFAULT 0,
    Igv DECIMAL(12,2) NOT NULL DEFAULT 0,
    Total DECIMAL(12,2) NOT NULL DEFAULT 0,
    FechaCreacion DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    FechaActualizacion DATETIME2 NULL
);

-- Compatibilidad si la base ya existía antes de agregar el destinatario.
IF COL_LENGTH('dbo.Cotizaciones','DirigidoA') IS NULL
    ALTER TABLE dbo.Cotizaciones ADD DirigidoA NVARCHAR(180) NULL;
GO

-- Limitar los estados a los tres utilizados por el sistema.
DECLARE @CheckName sysname;
SELECT TOP 1 @CheckName = cc.name
FROM sys.check_constraints cc
WHERE cc.parent_object_id = OBJECT_ID('dbo.Cotizaciones')
  AND cc.definition LIKE '%Estado%';
IF @CheckName IS NOT NULL
    EXEC('ALTER TABLE dbo.Cotizaciones DROP CONSTRAINT ' + QUOTENAME(@CheckName));
UPDATE dbo.Cotizaciones
SET Estado = CASE
    WHEN Estado = 'Modificada' OR Estado = 'Cambios solicitados' THEN 'Modificada'
    WHEN Estado = 'Aprobada' THEN 'Aprobada'
    ELSE 'Enviada' END
WHERE Estado NOT IN ('Enviada','Modificada','Aprobada');
ALTER TABLE dbo.Cotizaciones ADD CONSTRAINT CK_Cotizaciones_Estado
    CHECK (Estado IN ('Enviada','Modificada','Aprobada'));
GO

IF OBJECT_ID('dbo.DetalleCotizacion','U') IS NULL
CREATE TABLE dbo.DetalleCotizacion(
    DetalleId INT IDENTITY(1,1) PRIMARY KEY,
    CotizacionId INT NOT NULL FOREIGN KEY REFERENCES dbo.Cotizaciones(CotizacionId) ON DELETE CASCADE,
    Cantidad DECIMAL(12,2) NOT NULL CHECK(Cantidad > 0),
    Unidad NVARCHAR(20) NOT NULL DEFAULT 'UND.',
    Descripcion NVARCHAR(500) NOT NULL,
    Medida NVARCHAR(120) NULL,
    Material NVARCHAR(160) NULL,
    Impresion NVARCHAR(160) NULL,
    Acabados NVARCHAR(300) NULL,
    PrecioUnitario DECIMAL(12,2) NOT NULL CHECK(PrecioUnitario >= 0),
    TotalLinea AS (Cantidad * PrecioUnitario) PERSISTED
);

IF OBJECT_ID('dbo.Facturas','U') IS NULL
CREATE TABLE dbo.Facturas(
    FacturaId INT IDENTITY(1,1) PRIMARY KEY,
    Numero NVARCHAR(30) NOT NULL UNIQUE,
    CotizacionId INT NOT NULL UNIQUE FOREIGN KEY REFERENCES dbo.Cotizaciones(CotizacionId),
    OrdenCompra NVARCHAR(80) NOT NULL,
    FechaEmision DATE NOT NULL,
    Subtotal DECIMAL(12,2) NOT NULL,
    Igv DECIMAL(12,2) NOT NULL,
    Total DECIMAL(12,2) NOT NULL,
    Estado NVARCHAR(25) NOT NULL DEFAULT 'Registrada',
    Observaciones NVARCHAR(500) NULL,
    UsuarioId INT NOT NULL FOREIGN KEY REFERENCES dbo.Usuarios(UsuarioId),
    FechaRegistro DATETIME2 NOT NULL DEFAULT SYSDATETIME()
);
GO

/* Cliente: mantenimiento mediante procedimientos almacenados */
CREATE OR ALTER PROCEDURE dbo.usp_Cliente_Listar
    @Buscar NVARCHAR(120)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ClienteId,RazonSocial,Ruc,Contacto,Correo,Telefono,Direccion
    FROM dbo.Clientes
    WHERE Activo=1 AND (@Buscar IS NULL OR RazonSocial LIKE '%'+@Buscar+'%' OR Ruc LIKE '%'+@Buscar+'%')
    ORDER BY RazonSocial;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_Cliente_Guardar
    @ClienteId INT=0,@RazonSocial NVARCHAR(180),@Ruc NVARCHAR(11)=NULL,
    @Contacto NVARCHAR(120)=NULL,@Correo NVARCHAR(160)=NULL,@Telefono NVARCHAR(30)=NULL,@Direccion NVARCHAR(250)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @ClienteId=0
        INSERT dbo.Clientes(RazonSocial,Ruc,Contacto,Correo,Telefono,Direccion)
        VALUES(@RazonSocial,@Ruc,@Contacto,@Correo,@Telefono,@Direccion);
    ELSE
        UPDATE dbo.Clientes SET RazonSocial=@RazonSocial,Ruc=@Ruc,Contacto=@Contacto,
        Correo=@Correo,Telefono=@Telefono,Direccion=@Direccion WHERE ClienteId=@ClienteId;
END;
GO

/* Cotizaciones: cabecera y detalle se guardan en una sola transacción */
CREATE OR ALTER PROCEDURE dbo.usp_Cotizacion_Listar
    @Buscar NVARCHAR(120)=NULL,@Estado NVARCHAR(30)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.CotizacionId,c.Numero,c.FechaEmision,c.Estado,c.Subtotal,c.Igv,c.Total,
           cl.RazonSocial,cl.Ruc
    FROM dbo.Cotizaciones c INNER JOIN dbo.Clientes cl ON cl.ClienteId=c.ClienteId
    WHERE (@Buscar IS NULL OR c.Numero LIKE '%'+@Buscar+'%' OR cl.RazonSocial LIKE '%'+@Buscar+'%' OR c.OrdenCompra LIKE '%'+@Buscar+'%')
      AND (@Estado IS NULL OR @Estado='' OR c.Estado=@Estado)
    ORDER BY c.CotizacionId DESC;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_Cotizacion_Obtener
    @CotizacionId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.*,cl.RazonSocial,cl.Ruc,cl.Contacto,cl.Correo
    FROM dbo.Cotizaciones c INNER JOIN dbo.Clientes cl ON cl.ClienteId=c.ClienteId
    WHERE c.CotizacionId=@CotizacionId;
    SELECT * FROM dbo.DetalleCotizacion WHERE CotizacionId=@CotizacionId ORDER BY DetalleId;
END;
GO
IF OBJECT_ID('dbo.SeqCotizacion','SO') IS NULL EXEC('CREATE SEQUENCE dbo.SeqCotizacion AS INT START WITH 1 INCREMENT BY 1');
IF OBJECT_ID('dbo.SeqFactura','SO') IS NULL EXEC('CREATE SEQUENCE dbo.SeqFactura AS INT START WITH 1 INCREMENT BY 1');
IF TYPE_ID('dbo.DetalleCotizacionType') IS NULL
    EXEC('CREATE TYPE dbo.DetalleCotizacionType AS TABLE(Cantidad DECIMAL(12,2),Unidad NVARCHAR(20),Descripcion NVARCHAR(500),Medida NVARCHAR(120),Material NVARCHAR(160),Impresion NVARCHAR(160),Acabados NVARCHAR(300),PrecioUnitario DECIMAL(12,2))');
GO
CREATE OR ALTER PROCEDURE dbo.usp_Cotizacion_CambiarEstado
    @CotizacionId INT,@Estado NVARCHAR(30),@OrdenCompra NVARCHAR(80)=NULL,@FechaOrdenCompra DATE=NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Cotizaciones SET Estado=@Estado,
        OrdenCompra=COALESCE(@OrdenCompra,OrdenCompra),
        FechaOrdenCompra=COALESCE(@FechaOrdenCompra,FechaOrdenCompra),
        FechaActualizacion=SYSDATETIME()
    WHERE CotizacionId=@CotizacionId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Factura_Generar
    @CotizacionId INT,@OrdenCompra NVARCHAR(80),@FechaEmision DATE,@UsuarioId INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRAN;
    IF NOT EXISTS(SELECT 1 FROM dbo.Cotizaciones WHERE CotizacionId=@CotizacionId AND Estado='Aprobada')
        THROW 50001,'Solo se puede facturar una cotización aprobada.',1;
    IF EXISTS(SELECT 1 FROM dbo.Facturas WHERE CotizacionId=@CotizacionId)
        THROW 50002,'La cotización ya tiene una factura registrada.',1;
    DECLARE @Numero NVARCHAR(30)='REG-'+CONVERT(CHAR(8),GETDATE(),112)+'-'+RIGHT('00000'+CAST(NEXT VALUE FOR dbo.SeqFactura AS VARCHAR(5)),5);
    INSERT dbo.Facturas(Numero,CotizacionId,OrdenCompra,FechaEmision,Subtotal,Igv,Total,UsuarioId)
    SELECT @Numero,CotizacionId,@OrdenCompra,@FechaEmision,Subtotal,Igv,Total,@UsuarioId
    FROM dbo.Cotizaciones WHERE CotizacionId=@CotizacionId;
    UPDATE dbo.Cotizaciones SET OrdenCompra=@OrdenCompra WHERE CotizacionId=@CotizacionId;
    COMMIT;
END;
GO
IF OBJECT_ID('dbo.SeqFactura','SO') IS NULL
    EXEC('CREATE SEQUENCE dbo.SeqFactura AS INT START WITH 1 INCREMENT BY 1');
GO

CREATE OR ALTER PROCEDURE dbo.usp_Factura_Listar
    @Buscar NVARCHAR(120)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT f.FacturaId,f.Numero,f.OrdenCompra,f.FechaEmision,f.Total,f.Estado,c.Numero AS Cotizacion,cl.RazonSocial
    FROM dbo.Facturas f INNER JOIN dbo.Cotizaciones c ON c.CotizacionId=f.CotizacionId
    INNER JOIN dbo.Clientes cl ON cl.ClienteId=c.ClienteId
    WHERE @Buscar IS NULL OR f.Numero LIKE '%'+@Buscar+'%' OR f.OrdenCompra LIKE '%'+@Buscar+'%' OR cl.RazonSocial LIKE '%'+@Buscar+'%'
    ORDER BY f.FacturaId DESC;
END;
GO


CREATE OR ALTER PROCEDURE dbo.usp_Cotizacion_Guardar
    @CotizacionId INT=0,@ClienteId INT,@FechaEmision DATE,@ValidezDias INT,
    @IncluyeIgv BIT,@PorcentajeIgv DECIMAL(5,2),@FormaPago NVARCHAR(100)=NULL,
    @TiempoEntrega NVARCHAR(180)=NULL,@DirigidoA NVARCHAR(180)=NULL,@Observaciones NVARCHAR(1000)=NULL,
    @UsuarioId INT,@Estado NVARCHAR(30),@OrdenCompra NVARCHAR(80)=NULL,@FechaOrdenCompra DATE=NULL,
    @Lineas dbo.DetalleCotizacionType READONLY
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON; BEGIN TRAN;
    DECLARE @Sub DECIMAL(12,2),@Igv DECIMAL(12,2),@Total DECIMAL(12,2);
    SELECT @Sub=ISNULL(SUM(Cantidad*PrecioUnitario),0) FROM @Lineas;
    SET @Igv=CASE WHEN @IncluyeIgv=1 THEN ROUND(@Sub*@PorcentajeIgv/100,2) ELSE 0 END;
    SET @Total=@Sub+@Igv;
    IF @CotizacionId=0
    BEGIN
        DECLARE @Numero NVARCHAR(25)='COT-'+CONVERT(CHAR(8),GETDATE(),112)+'-'+RIGHT('00000'+CAST(NEXT VALUE FOR dbo.SeqCotizacion AS VARCHAR(5)),5);
        INSERT dbo.Cotizaciones(Numero,ClienteId,FechaEmision,ValidezDias,IncluyeIgv,PorcentajeIgv,FormaPago,TiempoEntrega,DirigidoA,Observaciones,Estado,OrdenCompra,FechaOrdenCompra,UsuarioId,Subtotal,Igv,Total)
        VALUES(@Numero,@ClienteId,@FechaEmision,@ValidezDias,@IncluyeIgv,@PorcentajeIgv,@FormaPago,@TiempoEntrega,@DirigidoA,@Observaciones,@Estado,@OrdenCompra,@FechaOrdenCompra,@UsuarioId,@Sub,@Igv,@Total);
        SET @CotizacionId=SCOPE_IDENTITY();
    END
    ELSE
    BEGIN
        UPDATE dbo.Cotizaciones SET ClienteId=@ClienteId,FechaEmision=@FechaEmision,ValidezDias=@ValidezDias,IncluyeIgv=@IncluyeIgv,
        PorcentajeIgv=@PorcentajeIgv,FormaPago=@FormaPago,TiempoEntrega=@TiempoEntrega,DirigidoA=@DirigidoA,Observaciones=@Observaciones,
        Estado=@Estado,OrdenCompra=@OrdenCompra,FechaOrdenCompra=@FechaOrdenCompra,Subtotal=@Sub,Igv=@Igv,Total=@Total,FechaActualizacion=SYSDATETIME()
        WHERE CotizacionId=@CotizacionId;
        DELETE dbo.DetalleCotizacion WHERE CotizacionId=@CotizacionId;
    END
    INSERT dbo.DetalleCotizacion(CotizacionId,Cantidad,Unidad,Descripcion,Medida,Material,Impresion,Acabados,PrecioUnitario)
    SELECT @CotizacionId,Cantidad,Unidad,Descripcion,Medida,Material,Impresion,Acabados,PrecioUnitario FROM @Lineas;
    COMMIT; SELECT @CotizacionId AS CotizacionId;
END;
GO
