# ElectroTech

Proyecto final de Bases de Datos Relacionales y SQL de Talendig. Preparado para la defensa de Manuel Fernández.

ElectroTech es una tienda ficticia de tecnología con ventas en varias sucursales. La base registra clientes, productos, pedidos y sus detalles; controla el inventario global y conserva los cambios de precios. Permite consultar ventas por sucursal sin dar al analista acceso directo a las tablas.

**Motor:** Microsoft SQL Server 2022. **Base:** `electrotech`. **Moneda:** pesos dominicanos (DOP). Todos los nombres, contactos, establecimientos y movimientos son datos de demostración.

## Archivo único

[proyectofinalsql.sql](proyectofinalsql.sql) reúne los seis scripts, las verificaciones finales y las consultas para ver todas las tablas. Se puede ejecutar completo en lugar de abrir los archivos por separado. Se verificó desde cero y al repetirlo en una base temporal independiente.

## Instalación local realizada

El proyecto está cargado en **`localhost,1434`**, base **`electrotech`**, dentro del contenedor `sql_server_container`. Actualizar el explorador de bases del editor para ver las siete tablas bajo `dbo`, la vista, el procedimiento y los triggers. Para consultar los datos instalados basta con ejecutar `03_consultas.sql` o `SELECT * FROM electrotech.dbo.vw_VentasDetalle;`.

Los seis scripts pueden volver a ejecutarse en orden sobre la instalación de demostración: `01` conserva la base y tablas existentes, `02` omite la carga cuando ya hay datos, `04` actualiza sus objetos, `05` conserva usuario y rol y `06` crea solo los índices faltantes. Las demostraciones de `02` y `04` requieren los registros de ejemplo originales y revierten sus cambios. No son migraciones para adaptar esquemas distintos ni para reparar una carga parcial.

Para **ver las tablas y sus datos**, ejecutar [consultas/ver_tablas.sql](consultas/ver_tablas.sql). Para los reportes, ejecutar `03_consultas.sql`. El proyecto usa el esquema **`dbo`**; los ejercicios adicionales del esquema **`clase`** son independientes. El listado de tablas distingue el esquema para no sumar registros de tablas homónimas.

## Ejecución desde cero

Se necesita una instancia de SQL Server 2022 y un editor compatible con T-SQL y separadores `GO`, por ejemplo SQL Server Management Studio. Para crear la base, los objetos y el usuario de demostración, ejecutar con una cuenta administradora de la instancia de prácticas. El analista usa permisos distintos y limitados.

1. Conectarse a una instancia donde **no exista `electrotech`**. Los scripts no borran ninguna base. Los nombres de bases pueden ignorar mayúsculas y minúsculas: `ElectroTech` y `electrotech` pueden identificar la misma base.
2. Abrir los seis archivos siguientes y ejecutarlos completos, uno a la vez y en orden. Si ocurre un error inesperado, detenerse y revisarlo antes de continuar.
3. Ejecutar opcionalmente [`pruebas/verificar.sql`](pruebas/verificar.sql) para comprobar los totales y casos adicionales.

| Orden | Archivo | Contenido y evidencia |
| --- | --- | --- |
| 1 | [01_ddl.sql](01_ddl.sql) | Crea la base y las tablas que falten, con PK, FK, UNIQUE, CHECK y DEFAULT con nombre; conserva las existentes. |
| 2 | [02_datos.sql](02_datos.sql) | Carga padres antes que hijos en una transacción solo si las siete tablas están vacías; conserva los datos existentes y demuestra restricciones. |
| 3 | [03_consultas.sql](03_consultas.sql) | Tres consultas con JOIN, dos agregaciones y una subconsulta, cada una con su pregunta. |
| 4 | [04_objetos.sql](04_objetos.sql) | Vista, procedimiento validado y dos triggers; incluye demostraciones de varias filas y reversión de cambios. |
| 5 | [05_seguridad.sql](05_seguridad.sql) | Usuario y rol de lectura de la vista; comprueba accesos permitidos y rechazados. |
| 6 | [06_indices.sql](06_indices.sql) | Crea solo los índices faltantes; verifica seis índices del proyecto y muestra lecturas lógicas y plan real. |

Para ensayar una **instalación desde cero**, usar una instancia nueva. Para revisar la instalación de demostración actual, pueden repetirse los seis scripts sin duplicar sus datos. No se incluye un borrado automático. Las pruebas utilizan `ROLLBACK`; los saltos en valores `IDENTITY` después de las pruebas son normales.

Los errores esperados se capturan y producen mensajes `OK`. Un error que no corresponda a la restricción comprobada se vuelve a lanzar. No ignorar mensajes de error inesperados.

## Modelo y reglas del negocio

![Diagrama entidad relación de ElectroTech](docs/diagrama_er.png)

También están disponibles el [diagrama vectorial](docs/diagrama_er.svg) y la [fuente Mermaid](docs/diagrama_er.mmd).

| Tabla | Función | Filas iniciales |
| --- | --- | ---: |
| Categorias | Clasificar productos sin repetir el nombre de la categoría en cada producto. | 10 |
| Clientes | Identificar compradores; correo único y teléfono opcional. | 10 |
| Sucursales | Identificar el punto de venta con un código único. | 10 |
| Productos | Guardar SKU, precio actual, inventario global y categoría. | 12 |
| Pedidos | Cabecera con fecha, cliente y sucursal obligatorios. | 10 |
| DetallePedidos | Relacionar pedidos y productos con cantidad y precio vendido. | 20 |
| AuditoriaPrecios | Conservar producto, precio anterior, precio nuevo, fecha y usuario. | 12 |

La relación **Pedidos N:M Productos** se resuelve con `DetallePedidos`. Su PK es `(ID_Pedido, ID_Producto)`: un producto aparece como máximo una vez por pedido; varias unidades se expresan con `Cantidad`. Las otras tablas usan un identificador `INT IDENTITY`. Email, SKU, nombre de categoría y código de sucursal tienen además restricciones `UNIQUE`.

No hay borrados en cascada. Una FK impide eliminar un cliente con pedidos, un pedido con detalle o un producto referenciado. Cantidad y precios deben ser mayores que cero; el stock puede ser cero, pero no negativo.

### Normalización hasta 3FN

- **1FN:** los campos contienen valores atómicos; cada línea relaciona un único pedido con un único producto.
- **2FN:** la fecha, el cliente y la sucursal dependen del pedido y están en `Pedidos`; el nombre y SKU dependen del producto y están en `Productos`. Cantidad y precio vendido describen la línea completa de `DetallePedidos`.
- **3FN:** los datos del cliente, categoría y sucursal se almacenan en sus propias tablas. No se repiten sus nombres o contactos en las tablas que solo necesitan una FK. El subtotal y el total de la venta se calculan al consultar.

`Productos.Precio` es el precio actual; `DetallePedidos.PrecioUnitario` conserva el precio acordado en esa venta, incluso si después cambia el catálogo. La auditoría representa hechos históricos; sus precios anteriores no se sustituyen por el precio actual.

### Inventario y auditoría

Se parte de 100 unidades por producto. `02_datos.sql` descuenta las 29 unidades vendidas durante la carga, antes de instalar los triggers. También realiza doce cambios simulados de precio y guarda sus valores anteriores y nuevos mediante `OUTPUT` y una variable de tabla. Así la tabla de auditoría tiene al menos diez filas desde la carga inicial.

Desde `04_objetos.sql`, el trigger de detalle suma los cambios por producto: descuenta inserciones, devuelve eliminaciones y aplica la diferencia en actualizaciones. Si un mismo producto aparece en varios pedidos dentro de una sentencia, se suman todas sus cantidades. Un stock negativo incumple `CK_Productos_Stock` y rechaza la operación. Para crear cabecera y detalle juntos, la aplicación o el script debe envolver ambos en una transacción, como demuestra `pruebas/verificar.sql`.

El segundo trigger registra únicamente cambios efectivos de precio, incluyendo actualizaciones de varias filas. `ORIGINAL_LOGIN()` identifica el login original de la conexión, incluso si se usa suplantación de usuario.

## Seguridad e índices

`AnalistaVentas` pertenece a `rol_AnalistaVentas` y solo recibe `SELECT` sobre `vw_VentasDetalle`. Además, el rol tiene denegaciones explícitas de lectura y escritura sobre las siete tablas y denegación de ejecución sobre `usp_VentasPorSucursal`. Puede consultar el reporte, pero no leer directamente los correos de `Clientes`, modificar productos ni ejecutar el procedimiento. La vista y sus tablas comparten propietario `dbo`; esto permite la cadena de propiedad sin conceder permisos directos sobre las tablas.

Es un **usuario `WITHOUT LOGIN`** para demostrar permisos con `EXECUTE AS USER` y `REVERT`. No inicia sesión desde una aplicación. Para una aplicación real habría que crear y asociar un login por el mecanismo de autenticación elegido; el repositorio no contiene contraseñas.

Los índices cubren FK y filtros por cliente, sucursal, fecha, categoría, producto vendido e historial de precios. La PK compuesta del detalle ya empieza por `ID_Pedido`, por lo que no se crea otro índice redundante solo para esa FK. Los índices también consumen espacio y tienen costo en inserciones y actualizaciones.

`06_indices.sql` muestra un plan real con `SET STATISTICS XML ON` y lecturas lógicas con `SET STATISTICS IO ON`. El optimizador puede preferir recorrer una tabla pequeña: no se garantiza un `Index Seek` ni una mejora de tiempo con diez pedidos. Abrir el XML del resultado para identificar el operador y el índice elegido.

## Resultados y comprobaciones

La carga debe producir **20 líneas de venta, 29 unidades y 262,050.00 DOP**. El teclado mecánico y la bocina portátil no tienen ventas; Diego Santos no tiene pedidos. La consulta de clientes con `LEFT JOIN` devuelve 11 filas porque Ana tiene dos pedidos y Diego aparece con pedido `NULL`.

La suite comprueba las restricciones, los triggers de varias filas, el rechazo completo de una venta sin stock, la auditoría, la reversión de una operación sobre varias tablas y los permisos del analista. Los resultados y el entorno probado están en [Validación](docs/VALIDACION.md); la salida completa está en [validacion.log](docs/validacion.log).

Para automatizar la ejecución en un contenedor de pruebas ya disponible, con `/opt/mssql-tools18/bin/sqlcmd` y `MSSQL_SA_PASSWORD` o `SA_PASSWORD` definidos:

```bash
python3 herramientas/validar.py --container NOMBRE_DEL_CONTENEDOR
```

También puede usarse `--server SERVIDOR --user USUARIO` con `sqlcmd` instalado localmente y la contraseña en la variable de entorno `SQLCMDPASSWORD`. El ejecutor se detiene al primer error y rechaza una instancia que ya contenga `electrotech`. La opción `-C` del ejecutor acepta el certificado del servidor para este entorno de prácticas; una conexión de producción debe validar un certificado de confianza.

## Defensa y alcance

El [guion de siete minutos y preguntas de práctica](docs/DEFENSA.md) indica qué explicar y qué resultados mostrar. No hace falta una presentación adicional para la demo: tener los seis scripts y el diagrama abiertos.

El modelo usa inventario global, una sola moneda y ventas sin impuestos, descuentos, pagos ni devoluciones formales. No lleva existencias por sucursal. Una mejora sería añadir inventario por sucursal y movimientos de entrada/salida, además de un procedimiento que registre la venta completa. La auditoría de precios es académica y no pretende ser un registro inviolable frente a un administrador.

La entrega local contiene los materiales para el repositorio. El bonus de GitHub también exige visibilidad pública y commits que reflejen el progreso real durante el curso: crear estos archivos al final no demuestra ese historial. Registrar cambios reales, sin inventar fechas ni etapas pasadas.

## Referencias

- Guía suministrada del curso: **S8 Defensa del Proyecto, Talendig**, sesión 8; rúbrica y lista de chequeo.
- [Microsoft: triggers que procesan varias filas](https://learn.microsoft.com/en-us/sql/relational-databases/triggers/create-dml-triggers-to-handle-multiple-rows-of-data?view=sql-server-ver17).
- [Microsoft: tablas inserted y deleted](https://learn.microsoft.com/en-us/sql/relational-databases/triggers/use-the-inserted-and-deleted-tables?view=sql-server-ver17).
- [Microsoft: EXECUTE AS](https://learn.microsoft.com/en-us/sql/t-sql/statements/execute-as-transact-sql?view=sql-server-ver17).
