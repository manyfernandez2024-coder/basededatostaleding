USE electrotech;
GO
SET NOCOUNT ON;
-- Usuario de demostración sin contraseña ni login de servidor.
-- Se prueba con EXECUTE AS; no permite iniciar sesión desde una aplicación.
-- EXEC prepara cada CREATE solo si falta el objeto. Evita los avisos de
-- duplicados del editor al revisar una base que ya está instalada.
IF DATABASE_PRINCIPAL_ID(N'rol_AnalistaVentas') IS NULL
    EXEC(N'CREATE ROLE rol_AnalistaVentas AUTHORIZATION dbo;');
IF DATABASE_PRINCIPAL_ID(N'AnalistaVentas') IS NULL
    EXEC(N'CREATE USER AnalistaVentas WITHOUT LOGIN;');
IF NOT EXISTS (
    SELECT 1 FROM sys.database_role_members
    WHERE role_principal_id = DATABASE_PRINCIPAL_ID(N'rol_AnalistaVentas')
      AND member_principal_id = DATABASE_PRINCIPAL_ID(N'AnalistaVentas')
)
    ALTER ROLE rol_AnalistaVentas ADD MEMBER AnalistaVentas;

GRANT SELECT ON OBJECT::dbo.vw_VentasDetalle TO rol_AnalistaVentas;

-- Reforzar el mínimo privilegio aunque el rol haya recibido permisos adicionales
-- en una instalación anterior o por una asignación administrativa posterior.
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.Categorias TO rol_AnalistaVentas;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.Clientes TO rol_AnalistaVentas;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.Sucursales TO rol_AnalistaVentas;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.Productos TO rol_AnalistaVentas;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.Pedidos TO rol_AnalistaVentas;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.DetallePedidos TO rol_AnalistaVentas;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.AuditoriaPrecios TO rol_AnalistaVentas;
DENY EXECUTE ON OBJECT::dbo.usp_VentasPorSucursal TO rol_AnalistaVentas;
GO

-- Permiso mínimo: únicamente lectura de la vista.
-- La cadena de propiedad dbo permite leerla sin otorgar acceso a las tablas.
DECLARE @LecturaBloqueada BIT = 0, @EscrituraBloqueada BIT = 0;
BEGIN TRY
    EXECUTE AS USER = N'AnalistaVentas';
    SELECT USER_NAME() AS UsuarioActual, COUNT(*) AS LineasVisibles
    FROM dbo.vw_VentasDetalle;
    IF ISNULL(HAS_PERMS_BY_NAME(N'dbo.vw_VentasDetalle', N'OBJECT', N'SELECT'), 0) <> 1
        THROW 51020, N'Fallo: falta permiso de lectura de la vista.', 1;

    BEGIN TRY
        EXEC(N'SELECT TOP (1) Email FROM dbo.Clientes;');
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 229 THROW;
        SET @LecturaBloqueada = 1;
        PRINT N'OK: el analista no puede leer directamente Clientes.';
    END CATCH;

    BEGIN TRY
        -- WHERE 1=0 prueba permisos sin modificar datos si hay una mala configuración.
        EXEC(N'UPDATE dbo.Productos SET Precio = 1 WHERE 1 = 0;');
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 229 THROW;
        SET @EscrituraBloqueada = 1;
        PRINT N'OK: el analista no puede modificar Productos.';
    END CATCH;

    IF ISNULL(HAS_PERMS_BY_NAME(N'dbo.Productos', N'OBJECT', N'INSERT'), 0) <> 0
       OR ISNULL(HAS_PERMS_BY_NAME(N'dbo.Productos', N'OBJECT', N'DELETE'), 0) <> 0
       OR ISNULL(HAS_PERMS_BY_NAME(N'dbo.usp_VentasPorSucursal', N'OBJECT', N'EXECUTE'), 0) <> 0
       OR ISNULL(HAS_PERMS_BY_NAME(N'dbo.Clientes', N'OBJECT', N'SELECT'), 0) <> 0
        THROW 51021, N'Fallo: el analista tiene permisos adicionales.', 1;
    REVERT;
END TRY
BEGIN CATCH
    IF USER_NAME() = N'AnalistaVentas' REVERT;
    THROW;
END CATCH;
IF @LecturaBloqueada = 0 OR @EscrituraBloqueada = 0
    THROW 51022, N'Fallo: se permitió acceso fuera de la vista.', 1;
SELECT USER_NAME() AS UsuarioRestaurado;
PRINT N'OK: usuario de mínimo privilegio verificado y contexto restaurado.';
GO
