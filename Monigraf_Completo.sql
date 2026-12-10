/* ============================================================
   MONIGRAF EIRL - SCRIPT UNIFICADO DE BASE DE DATOS
   SQL Server / SSMS

   Contiene:
   1. Base de datos y tablas
   2. Secuencias y tipo de tabla
   3. Procedimientos de clientes
   4. Procedimientos de cotizaciones
   5. Procedimientos de facturación

   El script no elimina tablas ni datos existentes.
   ============================================================ */

IF DB_ID(N'Monigraf') IS NULL
    CREATE DATABASE Monigraf;
GO
USE Monigraf;
GO

/* ============================================================
   1. TABLAS
   ============================================================ */

IF OBJECT_ID('dbo.Usuarios','U') IS NULL
BEGIN
    CREATE TABLE dbo.Usuarios(
        UsuarioId INT IDENTITY(1,1) PRIMARY KEY,
        Nombre NVARCHAR(120) NOT NULL,
        Correo NVARCHAR(160) NOT NULL UNIQUE,
        PasswordHash NVARCHAR(500) NOT NULL,
        Rol NVARCHAR(30) NOT NULL
            CONSTRAINT CK_Usuarios_Rol CHECK(Rol IN ('Administrador','Cotizador')),
        Activo BIT NOT NULL CONSTRAINT DF_Usuarios_Activo DEFAULT 1,
        FechaRegistro DATETIME2 NOT NULL CONSTRAINT DF_Usuarios_Fecha DEFAULT SYSDATETIME()
    );
END;
GO

IF OBJECT_ID('dbo.Clientes','U') IS NULL
BEGIN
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
END;
GO

/* Un RUC no se puede repetir, incluso si el cliente está desactivado. */
IF NOT EXISTS(
    SELECT 1 FROM sys.indexes
    WHERE name = 'UX_Clientes_Ruc'
      AND object_id = OBJECT_ID('dbo.Clientes')
)
BEGIN
    CREATE UNIQUE INDEX UX_Clientes_Ruc
        ON dbo.Clientes(Ruc)
        WHERE Ruc IS NOT NULL AND Ruc <> '';
END;
GO

IF OBJECT_ID('dbo.Cotizaciones','U') IS NULL
BEGIN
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
END;
GO

/* Compatibilidad con bases anteriores que aún no tenían DirigidoA. */
IF COL_LENGTH('dbo.Cotizaciones','DirigidoA') IS NULL
    ALTER TABLE dbo.Cotizaciones ADD DirigidoA NVARCHAR(180) NULL;
GO

/* Normalizar y restringir los estados admitidos por el sistema. */
DECLARE @CheckName sysname;
SELECT TOP 1 @CheckName = cc.name
FROM sys.check_constraints cc
WHERE cc.parent_object_id = OBJECT_ID('dbo.Cotizaciones')
  AND cc.definition LIKE '%Estado%';

IF @CheckName IS NOT NULL
    EXEC('ALTER TABLE dbo.Cotizaciones DROP CONSTRAINT ' + QUOTENAME(@CheckName));

UPDATE dbo.Cotizaciones
SET Estado = CASE
    WHEN Estado IN ('Modificada','Cambios solicitados') THEN 'Modificada'
    WHEN Estado = 'Aprobada' THEN 'Aprobada'
    ELSE 'Enviada'
END
WHERE Estado NOT IN ('Enviada','Modificada','Aprobada');

IF NOT EXISTS(
    SELECT 1 FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID('dbo.Cotizaciones')
      AND name = 'CK_Cotizaciones_Estado'
)
BEGIN
    ALTER TABLE dbo.Cotizaciones
        ADD CONSTRAINT CK_Cotizaciones_Estado
        CHECK (Estado IN ('Enviada','Modificada','Aprobada'));
END;
GO

IF OBJECT_ID('dbo.DetalleCotizacion','U') IS NULL
BEGIN
    CREATE TABLE dbo.DetalleCotizacion(
        DetalleId INT IDENTITY(1,1) PRIMARY KEY,
        CotizacionId INT NOT NULL
            FOREIGN KEY REFERENCES dbo.Cotizaciones(CotizacionId) ON DELETE CASCADE,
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
END;
GO

IF OBJECT_ID('dbo.Facturas','U') IS NULL
BEGIN
    CREATE TABLE dbo.Facturas(
        FacturaId INT IDENTITY(1,1) PRIMARY KEY,
        Numero NVARCHAR(30) NOT NULL UNIQUE,
        CotizacionId INT NOT NULL UNIQUE
            FOREIGN KEY REFERENCES dbo.Cotizaciones(CotizacionId),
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
END;
GO

/* ============================================================
   2. SECUENCIAS Y TIPO DE TABLA (dependencias de procedimientos)
   ============================================================ */

IF OBJECT_ID('dbo.SeqCotizacion','SO') IS NULL
    EXEC('CREATE SEQUENCE dbo.SeqCotizacion AS INT START WITH 1 INCREMENT BY 1');
GO

IF OBJECT_ID('dbo.SeqFactura','SO') IS NULL
    EXEC('CREATE SEQUENCE dbo.SeqFactura AS INT START WITH 1 INCREMENT BY 1');
GO

IF TYPE_ID('dbo.DetalleCotizacionType') IS NULL
BEGIN
    EXEC('CREATE TYPE dbo.DetalleCotizacionType AS TABLE(
        Cantidad DECIMAL(12,2),
        Unidad NVARCHAR(20),
        Descripcion NVARCHAR(500),
        Medida NVARCHAR(120),
        Material NVARCHAR(160),
        Impresion NVARCHAR(160),
        Acabados NVARCHAR(300),
        PrecioUnitario DECIMAL(12,2)
    )');
END;
GO

/* ============================================================
   3. PROCEDIMIENTOS DE CLIENTES
   ============================================================ */

CREATE OR ALTER PROCEDURE dbo.usp_Cliente_Listar
    @Buscar NVARCHAR(120) = NULL,
    @Activo BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    SELECT ClienteId, RazonSocial, Ruc, Contacto, Correo, Telefono, Direccion
    FROM dbo.Clientes
    WHERE Activo = @Activo
      AND (
          @Buscar IS NULL
          OR RazonSocial LIKE '%' + @Buscar + '%'
          OR Ruc LIKE '%' + @Buscar + '%'
      )
    ORDER BY RazonSocial;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Cliente_Guardar
    @ClienteId INT = 0,
    @RazonSocial NVARCHAR(180),
    @Ruc NVARCHAR(11) = NULL,
    @Contacto NVARCHAR(120) = NULL,
    @Correo NVARCHAR(160) = NULL,
    @Telefono NVARCHAR(30) = NULL,
    @Direccion NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Ruc IS NOT NULL AND LTRIM(RTRIM(@Ruc)) <> ''
    BEGIN
        IF EXISTS(
            SELECT 1 FROM dbo.Clientes
            WHERE Ruc = @Ruc AND ClienteId <> @ClienteId
        )
            THROW 50003, 'Este RUC ya se encuentra registrado.', 1;
    END;

    IF @ClienteId = 0
    BEGIN
        INSERT dbo.Clientes(RazonSocial, Ruc, Contacto, Correo, Telefono, Direccion)
        VALUES(@RazonSocial, @Ruc, @Contacto, @Correo, @Telefono, @Direccion);
    END
    ELSE
    BEGIN
        UPDATE dbo.Clientes
        SET RazonSocial = @RazonSocial,
            Ruc = @Ruc,
            Contacto = @Contacto,
            Correo = @Correo,
            Telefono = @Telefono,
            Direccion = @Direccion
        WHERE ClienteId = @ClienteId;

        IF @@ROWCOUNT = 0
            THROW 50004, 'No se encontró el cliente que se desea actualizar.', 1;
    END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Cliente_Desactivar
    @ClienteId INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS(
        SELECT 1 FROM dbo.Clientes
        WHERE ClienteId = @ClienteId AND Activo = 1
    )
        THROW 50001, 'El cliente no existe o ya está desactivado.', 1;

    UPDATE dbo.Clientes
    SET Activo = 0
    WHERE ClienteId = @ClienteId AND Activo = 1;

    SELECT 1 AS Resultado;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Cliente_Reactivar
    @ClienteId INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS(
        SELECT 1 FROM dbo.Clientes
        WHERE ClienteId = @ClienteId AND Activo = 0
    )
        THROW 50002, 'El cliente no existe o ya está activo.', 1;

    UPDATE dbo.Clientes
    SET Activo = 1
    WHERE ClienteId = @ClienteId;

    SELECT 1 AS Resultado;
END;
GO

/* ============================================================
   4. PROCEDIMIENTOS DE COTIZACIONES
   ============================================================ */

CREATE OR ALTER PROCEDURE dbo.usp_Cotizacion_Listar
    @Buscar NVARCHAR(120) = NULL,
    @Estado NVARCHAR(30) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT c.CotizacionId, c.Numero, c.FechaEmision, c.Estado,
           c.Subtotal, c.Igv, c.Total, cl.RazonSocial, cl.Ruc
    FROM dbo.Cotizaciones c
    INNER JOIN dbo.Clientes cl ON cl.ClienteId = c.ClienteId
    WHERE (@Buscar IS NULL
           OR c.Numero LIKE '%' + @Buscar + '%'
           OR cl.RazonSocial LIKE '%' + @Buscar + '%'
           OR c.OrdenCompra LIKE '%' + @Buscar + '%')
      AND (@Estado IS NULL OR @Estado = '' OR c.Estado = @Estado)
    ORDER BY c.CotizacionId DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Cotizacion_Obtener
    @CotizacionId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT c.*, cl.RazonSocial, cl.Ruc, cl.Contacto, cl.Correo
    FROM dbo.Cotizaciones c
    INNER JOIN dbo.Clientes cl ON cl.ClienteId = c.ClienteId
    WHERE c.CotizacionId = @CotizacionId;

    SELECT *
    FROM dbo.DetalleCotizacion
    WHERE CotizacionId = @CotizacionId
    ORDER BY DetalleId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Cotizacion_Guardar
    @CotizacionId INT = 0,
    @ClienteId INT,
    @FechaEmision DATE,
    @ValidezDias INT,
    @IncluyeIgv BIT,
    @PorcentajeIgv DECIMAL(5,2),
    @FormaPago NVARCHAR(100) = NULL,
    @TiempoEntrega NVARCHAR(180) = NULL,
    @DirigidoA NVARCHAR(180) = NULL,
    @Observaciones NVARCHAR(1000) = NULL,
    @UsuarioId INT,
    @Estado NVARCHAR(30),
    @OrdenCompra NVARCHAR(80) = NULL,
    @FechaOrdenCompra DATE = NULL,
    @Lineas dbo.DetalleCotizacionType READONLY
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @ClienteId <= 0
        THROW 50010, 'Debe seleccionar un cliente.', 1;

    IF NOT EXISTS(SELECT 1 FROM dbo.Clientes WHERE ClienteId = @ClienteId AND Activo = 1)
        THROW 50016, 'El cliente seleccionado no existe o está desactivado.', 1;

    IF @ValidezDias <= 0
        THROW 50011, 'La validez debe ser mayor que cero.', 1;

    IF @PorcentajeIgv < 0
        THROW 50012, 'El porcentaje de IGV no puede ser negativo.', 1;

    IF NOT EXISTS(SELECT 1 FROM @Lineas)
        THROW 50013, 'Debe agregar al menos un producto o trabajo.', 1;

    IF EXISTS(
        SELECT 1 FROM @Lineas
        WHERE Cantidad <= 0
           OR Cantidad <> FLOOR(Cantidad)
           OR PrecioUnitario < 0
    )
        THROW 50014, 'La cantidad debe ser un entero positivo y el precio no puede ser negativo.', 1;

    DECLARE @Importe DECIMAL(12,2);
    DECLARE @Sub DECIMAL(12,2);
    DECLARE @Igv DECIMAL(12,2);
    DECLARE @Total DECIMAL(12,2);

    SELECT @Importe = ISNULL(SUM(Cantidad * PrecioUnitario), 0)
    FROM @Lineas;

    IF @IncluyeIgv = 1
    BEGIN
        SET @Total = @Importe;
        SET @Sub = ROUND(@Total / (1 + @PorcentajeIgv / 100.0), 2);
        SET @Igv = @Total - @Sub;
    END
    ELSE
    BEGIN
        SET @Sub = @Importe;
        SET @Igv = ROUND(@Sub * @PorcentajeIgv / 100.0, 2);
        SET @Total = @Sub + @Igv;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @CotizacionId = 0
        BEGIN
            DECLARE @Numero NVARCHAR(25) =
                'COT-' + CONVERT(CHAR(8), GETDATE(), 112) + '-' +
                RIGHT('00000' + CAST(NEXT VALUE FOR dbo.SeqCotizacion AS VARCHAR(5)), 5);

            INSERT dbo.Cotizaciones(
                Numero, ClienteId, FechaEmision, ValidezDias,
                IncluyeIgv, PorcentajeIgv, FormaPago, TiempoEntrega,
                DirigidoA, Observaciones, Estado, OrdenCompra,
                FechaOrdenCompra, UsuarioId, Subtotal, Igv, Total
            )
            VALUES(
                @Numero, @ClienteId, @FechaEmision, @ValidezDias,
                @IncluyeIgv, @PorcentajeIgv, @FormaPago, @TiempoEntrega,
                @DirigidoA, @Observaciones, @Estado, @OrdenCompra,
                @FechaOrdenCompra, @UsuarioId, @Sub, @Igv, @Total
            );

            SET @CotizacionId = SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            UPDATE dbo.Cotizaciones
            SET ClienteId = @ClienteId,
                FechaEmision = @FechaEmision,
                ValidezDias = @ValidezDias,
                IncluyeIgv = @IncluyeIgv,
                PorcentajeIgv = @PorcentajeIgv,
                FormaPago = @FormaPago,
                TiempoEntrega = @TiempoEntrega,
                DirigidoA = @DirigidoA,
                Observaciones = @Observaciones,
                Estado = @Estado,
                OrdenCompra = @OrdenCompra,
                FechaOrdenCompra = @FechaOrdenCompra,
                Subtotal = @Sub,
                Igv = @Igv,
                Total = @Total,
                FechaActualizacion = SYSDATETIME()
            WHERE CotizacionId = @CotizacionId;

            IF @@ROWCOUNT = 0
                THROW 50015, 'No se encontró la cotización.', 1;

            DELETE dbo.DetalleCotizacion
            WHERE CotizacionId = @CotizacionId;
        END;

        INSERT dbo.DetalleCotizacion(
            CotizacionId, Cantidad, Unidad, Descripcion,
            Medida, Material, Impresion, Acabados, PrecioUnitario
        )
        SELECT @CotizacionId, Cantidad, Unidad, Descripcion,
               Medida, Material, Impresion, Acabados, PrecioUnitario
        FROM @Lineas;

        COMMIT TRANSACTION;
        SELECT @CotizacionId AS CotizacionId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Cotizacion_CambiarEstado
    @CotizacionId INT,
    @Estado NVARCHAR(30),
    @OrdenCompra NVARCHAR(80) = NULL,
    @FechaOrdenCompra DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Estado NOT IN ('Enviada','Modificada','Aprobada')
        THROW 50020, 'El estado indicado no es válido.', 1;

    UPDATE dbo.Cotizaciones
    SET Estado = @Estado,
        OrdenCompra = COALESCE(@OrdenCompra, OrdenCompra),
        FechaOrdenCompra = COALESCE(@FechaOrdenCompra, FechaOrdenCompra),
        FechaActualizacion = SYSDATETIME()
    WHERE CotizacionId = @CotizacionId;

    IF @@ROWCOUNT = 0
        THROW 50021, 'No se encontró la cotización.', 1;
END;
GO

/* ============================================================
   5. PROCEDIMIENTOS DE FACTURACIÓN (REGISTRO INTERNO)
   ============================================================ */

CREATE OR ALTER PROCEDURE dbo.usp_Factura_Generar
    @CotizacionId INT,
    @OrdenCompra NVARCHAR(80),
    @FechaEmision DATE,
    @UsuarioId INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS(
            SELECT 1 FROM dbo.Cotizaciones
            WHERE CotizacionId = @CotizacionId AND Estado = 'Aprobada'
        )
            THROW 50030, 'Solo se puede registrar una cotización aprobada.', 1;

        IF EXISTS(SELECT 1 FROM dbo.Facturas WHERE CotizacionId = @CotizacionId)
            THROW 50031, 'La cotización ya tiene un registro de facturación.', 1;

        IF NULLIF(LTRIM(RTRIM(@OrdenCompra)), '') IS NULL
            THROW 50032, 'Debe indicar una orden de compra.', 1;

        DECLARE @Numero NVARCHAR(30) =
            'REG-' + CONVERT(CHAR(8), GETDATE(), 112) + '-' +
            RIGHT('00000' + CAST(NEXT VALUE FOR dbo.SeqFactura AS VARCHAR(5)), 5);

        INSERT dbo.Facturas(
            Numero, CotizacionId, OrdenCompra, FechaEmision,
            Subtotal, Igv, Total, UsuarioId
        )
        SELECT @Numero, CotizacionId, @OrdenCompra, @FechaEmision,
               Subtotal, Igv, Total, @UsuarioId
        FROM dbo.Cotizaciones
        WHERE CotizacionId = @CotizacionId;

        UPDATE dbo.Cotizaciones
        SET OrdenCompra = @OrdenCompra
        WHERE CotizacionId = @CotizacionId;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Factura_Listar
    @Buscar NVARCHAR(120) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT f.FacturaId, f.Numero, f.OrdenCompra, f.FechaEmision,
           f.Total, f.Estado, c.Numero AS Cotizacion, cl.RazonSocial
    FROM dbo.Facturas f
    INNER JOIN dbo.Cotizaciones c ON c.CotizacionId = f.CotizacionId
    INNER JOIN dbo.Clientes cl ON cl.ClienteId = c.ClienteId
    WHERE @Buscar IS NULL
       OR f.Numero LIKE '%' + @Buscar + '%'
       OR f.OrdenCompra LIKE '%' + @Buscar + '%'
       OR cl.RazonSocial LIKE '%' + @Buscar + '%'
    ORDER BY f.FacturaId DESC;
END;
GO

/* ============================================================
   FIN DEL SCRIPT

   NOTAS:
   - No se inserta un usuario administrador con contraseña en texto
     plano. Crear el usuario desde el mecanismo seguro de la aplicación
     para que PasswordHash contenga un hash válido.
   - Facturas representa el registro interno de la orden de compra y
     no una emisión electrónica tributaria ante SUNAT.
   - Para una instalación nueva, ejecutar este archivo completo.
   - Para una base existente, realizar respaldo antes de ejecutar.
   ============================================================ */
