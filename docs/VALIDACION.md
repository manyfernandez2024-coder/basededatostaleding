# Validación de ElectroTech

Los seis scripts se ejecutaron completos y en orden desde una base inexistente el **4 de diciembre de 2026**. Después de corregir su repetición se probaron también una segunda vez y sobre la instalación actual. Todas las comprobaciones terminaron sin errores inesperados. La evidencia más reciente se conserva en [`revision_scripts.log`](revision_scripts.log); la primera instalación está en [`validacion.log`](validacion.log).

## Entorno probado

- Microsoft SQL Server 2022 Developer, RTM-CU28, versión **16.0.4325.4**, Linux x64.
- Instalación en el contenedor activo `sql_server_container`, accesible en `localhost,1434`, con la imagen `mcr.microsoft.com/mssql/server:2022-latest`.
- Cliente `sqlcmd` de `/opt/mssql-tools18/bin`, con `-b` para detenerse al primer error no capturado.
- Ejecutor: `python3 herramientas/validar.py --container sql_server_container`.
- Base instalada y probada: `electrotech`. Antes de la instalación se comprobó que la instancia solo contenía las bases del sistema.

La primera validación aislada, anterior al cambio de nombre solicitado, se conserva en `validacion_defensa_inicial.log`. La evidencia vigente de la instalación real es `validacion.log`. La comprobación final de índices filtra las tablas del sistema, porque esta versión también expone índices internos cuyo nombre comienza por `IX_`.

## Evidencias

| Comprobación | Resultado observado |
| --- | --- |
| Instalación 01 a 06 | Los seis archivos terminaron con código de salida 0. |
| Carga mínima | Categorías 10, clientes 10, sucursales 10, productos 12, pedidos 10, detalles 20, auditoría 12. |
| Totales | 29 unidades y 262,050.00 DOP. |
| Cantidad cero | Rechazada por `CK_DetallePedidos_Cantidad`. |
| Borrar cliente con pedidos | Rechazado por `FK_Pedidos_Clientes`. |
| Correo repetido | Rechazado por `UQ_Clientes_Email`. |
| Pedido con cliente inexistente | Rechazado por la FK. |
| Procedimiento con NULL | Rechazado con error controlado 51001. |
| INSERT de tres líneas | Stock del producto 11: 100 → 95; producto 12: 100 → 96. |
| UPDATE de las tres líneas | Se descontaron solo las unidades adicionales: stocks 93 y 95. |
| DELETE de las tres líneas | Se devolvieron las unidades y ambos stocks regresaron a 100. |
| Venta sin stock suficiente | Se rechazaron todas las líneas y no quedaron cambios de inventario. |
| Auditoría multifila | Tres cambios efectivos produjeron tres registros; un UPDATE sin cambio no añadió registros. |
| Usuario analista | Leyó las 20 líneas de la vista; lectura directa de Clientes y modificación de Productos rechazadas con error 229. |
| Permisos adicionales | Sin INSERT/DELETE sobre Productos ni EXECUTE sobre el procedimiento. |
| Restauración de contexto | `REVERT` devolvió la sesión al usuario original. |
| Índices | Se encontraron los seis índices secundarios esperados. |
| Plan real por fecha | Se observó `Index Seek` sobre `IX_Pedidos_Fecha`; 2 lecturas lógicas en Pedidos. |
| Transacción con error en segunda línea | Se revirtieron cabecera, primera línea e inventario. |
| Cambio del producto de una línea | Se devolvió stock al producto anterior y se descontó al nuevo. |
| Cierre de pruebas | Ninguna transacción quedó abierta. |

Las demostraciones revierten sus cambios; los registros de auditoría iniciales siguen siendo doce. Los valores IDENTITY consumidos durante pruebas pueden dejar huecos sin afectar los conteos ni las relaciones.

El plan y las lecturas corresponden a esta muestra pequeña y a esta ejecución. No constituyen una prueba de rendimiento a escala ni una prueba de carga concurrente. El diagrama PNG se revisó visualmente para comprobar legibilidad, claves y cardinalidades.

## Correspondencia con la rúbrica

| Requisito de entrega | Dónde revisarlo |
| --- | --- |
| Al menos cinco entidades, N:M resuelta y 3FN | Siete tablas, `docs/diagrama_er.png` y normalización en README. |
| Tipos y restricciones con nombre | `01_ddl.sql`. |
| Diez filas por tabla y transacciones | `02_datos.sql` y `pruebas/verificar.sql`. |
| Tres JOIN y tres agregaciones o subconsultas | `03_consultas.sql`: seis preguntas comentadas. |
| Vista, procedimiento validado y trigger multifila | `04_objetos.sql`, con dos triggers y sus pruebas. |
| Usuario mínimo e índices justificados con pruebas | `05_seguridad.sql` y `06_indices.sql`. |
| Seis scripts ordenados y README | Raíz del repositorio y ejecución automatizada. |
| Defensa de siete minutos | `docs/DEFENSA.md`; requiere ensayo del estudiante. |
| Bonus de GitHub | Pendiente de publicación pública e historial real; no lo acredita una ejecución local. |

## Repetición del script de estructura

Después de ajustar `01_ddl.sql` para comprobar la existencia de la base y de cada tabla, se volvió a ejecutar sobre `electrotech` instalada. Terminó sin errores. Se compararon los datos completos de las siete tablas antes y después, ordenados por sus claves y serializados como JSON; fueron idénticos.

## Revisión de problemas y repetición de los seis scripts

Se corrigieron tres problemas adicionales:

- `02_datos.sql` detenía la ejecución si los ejemplos ya estaban cargados. Ahora omite la carga al encontrar datos en cualquiera de las siete tablas y los conserva; no vuelve a insertar ni a descontar existencias. No completa automáticamente una carga parcial.
- `06_indices.sql` intentaba crear índices ya existentes. Ahora comprueba el nombre y la tabla antes de crearlos, y limita las comprobaciones a los objetos del proyecto.
- El visor agrupaba únicamente por nombre de tabla y sumaba registros de `dbo` y `clase`. Ahora muestra el esquema y filtra `dbo`. Los seis ejercicios de `clase` permanecen separados.

Se verificaron tres recorridos completos con `sqlcmd -b`: instalación en una base temporal nueva, segunda ejecución sobre esa misma base y ejecución sobre `electrotech` existente. En cada recorrido se ejecutaron `01` a `06` y `pruebas/verificar.sql`. No hubo errores inesperados.

Las comparaciones JSON, ordenadas por PK, comprobaron que no cambiaron los datos después de repetir los scripts. En la instalación existente se compararon las siete tablas de `dbo` y las seis de `clase`. La única base eliminada fue la temporal creada para la revisión; `electrotech` se conserva. Los valores internos de IDENTITY pueden avanzar durante pruebas revertidas, como se explica en README.

El visor `consultas/ver_tablas.sql` también se ejecutó sin errores. `dbo` conserva 10 categorías, 10 clientes, 10 sucursales, 12 productos, 10 pedidos, 20 detalles y 12 registros de auditoría: 29 unidades vendidas y 262,050.00 DOP.
