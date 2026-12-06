# Defensa de ElectroTech

Guion de práctica para Manuel Fernández: siete minutos de demostración y tres minutos de preguntas. Ajustar las frases a lo que puedas explicar con tus propias palabras.

## Antes de comenzar

Tener SQL Server conectado a una instancia donde no exista `electrotech`, los seis scripts abiertos en orden y el diagrama visible. Usar letra grande. Ensayar la secuencia completa con reloj. Mantener abierto `docs/VALIDACION.md` como apoyo de resultados, sin sustituir la ejecución en vivo.

## Minuto 0 a 1 — Negocio y modelo

“ElectroTech vende productos tecnológicos en distintas sucursales. Esta base organiza clientes y pedidos, controla existencias globales y permite saber cuánto se vende por sucursal.”

Mostrar el diagrama y señalar el recorrido `Clientes → Pedidos → DetallePedidos → Productos`.

“Un pedido tiene varios productos y un producto puede estar en varios pedidos. Resuelvo esa relación muchos a muchos con DetallePedidos. Su llave primaria combina pedido y producto. La cantidad indica cuántas unidades se compraron.”

Explicar que `Sucursales` identifica dónde se hizo la venta y `Categorias` clasifica el catálogo. La auditoría registra los cambios de precio. El inventario de este alcance es global.

## Minuto 1 a 3 — Crear todo y mostrar una restricción

Ejecutar completos `01_ddl.sql` a `06_indices.sql`, esperando que termine cada uno antes de pasar al siguiente. No leer cada fila de los resultados. Los errores de demostración ya están capturados; se muestran como mensajes `OK`.

En `02_datos.sql`, mostrar el conteo: cada tabla tiene al menos diez filas. Localizar el mensaje **CHECK rechazó cantidad cero**.

“Esta restricción evita registrar una venta con cantidad cero. También hay claves foráneas que impiden borrar un cliente que tiene pedidos. La carga de varias tablas está en una transacción: si algo falla, se revierte.”

## Minuto 3 a 6 — Explicar el código

**JOIN y agregación, aproximadamente un minuto.** Mostrar JOIN 1 y AGREGACIÓN 1 de `03_consultas.sql`.

“El JOIN conecta la cabecera del pedido con su cliente, sucursal, productos y detalle. Multiplico cantidad por el precio que se cobró, no por el precio actual del catálogo. Para el reporte por sucursal agrupo las líneas y sumo sus importes. COUNT DISTINCT evita contar el mismo pedido varias veces.”

**Trigger, aproximadamente un minuto.** Mostrar `trg_Detalle_ActualizarStock` y la sección DEMO MULTIFILA de `04_objetos.sql`.

“Un trigger se ejecuta por sentencia, y inserted y deleted pueden contener varias filas. Sumo el cambio por producto. En este INSERT hay tres líneas, dos del producto 11: se descuentan cinco unidades del 11 y cuatro del 12. UPDATE aplica la diferencia y DELETE devuelve las unidades.”

Resultados durante la prueba: producto 11 queda en 95 y producto 12 en 96. Si se solicita más stock del disponible, falla el CHECK y se revierte toda la venta. Las pruebas hacen `ROLLBACK` para conservar la carga original.

**Permisos e índice, aproximadamente un minuto.** Mostrar los mensajes de `05_seguridad.sql` y el listado de `06_indices.sql`.

“AnalistaVentas solo puede leer la vista. La prueba cambia a ese usuario, consulta el reporte e intenta leer Clientes y modificar Productos; las dos operaciones se rechazan. REVERT restaura el usuario anterior. Para el reporte por fecha creé un índice en Fecha; reviso el plan real y las lecturas lógicas para comprobar cómo lo usa el motor.”

## Minuto 6 a 7 — Cierre

Elegir una dificultad que hayas practicado y puedas demostrar. Un ejemplo de cierre que puedes adaptar:

“La parte más delicada del diseño es mantener el stock cuando una sentencia afecta varias líneas. Lo resolví agrupando los cambios por producto y comprobando inserciones, modificaciones y eliminaciones. Con más tiempo incorporaría inventario por sucursal y un procedimiento para registrar la venta completa. La base permite consultar 20 líneas, 29 unidades vendidas y un total de 262,050 pesos.”

## Preguntas para practicar

| Pregunta | Respuesta que debes poder explicar |
| --- | --- |
| ¿Por qué esa PK en DetallePedidos? | Pedido y producto identifican una línea. Evita repetir el mismo producto dentro del pedido; Cantidad representa sus unidades. |
| ¿Por qué IDENTITY y además UNIQUE? | El ID identifica internamente; UNIQUE protege una regla del negocio, como no repetir un SKU o correo. |
| ¿En qué forma normal está? | Valores atómicos en 1FN; atributos separados según su clave en 2FN; datos de cliente, categoría y sucursal separados para evitar dependencias transitivas en 3FN. |
| ¿Por qué conservar PrecioUnitario? | Es el precio histórico de esa venta; el precio del catálogo puede cambiar. |
| ¿Puedo borrar un cliente con pedidos? | No. FK_Pedidos_Clientes lo impide. No se definió borrado en cascada. |
| ¿Por qué LEFT JOIN en clientes? | Conserva a Diego, que no tiene pedidos. INNER JOIN lo excluye. |
| ¿Qué pasa si quitas GROUP BY? | Con columnas no agregadas junto a SUM, SQL Server rechaza la consulta. Si también se quitan esas columnas, se obtiene un total global, no por sucursal. |
| ¿WHERE o HAVING? | WHERE filtra filas antes de agrupar; HAVING filtra grupos después de calcular sus agregados. |
| ¿Qué hace el trigger con tres filas? | Suma todas por producto; dos líneas del mismo producto producen un único cambio acumulado de stock. |
| ¿Y si cambio el producto de una línea? | deleted devuelve las unidades al producto anterior; inserted descuenta al nuevo. Está probado en verificar.sql. |
| ¿Qué pasa con una venta sin stock? | La actualización del stock incumple CK_Productos_Stock y se rechaza; la transacción debe abarcar cabecera y detalle para revertir toda la venta. |
| ¿Qué puede hacer el analista? | SELECT en la vista. No tiene permisos directos sobre tablas ni EXECUTE en el procedimiento. |
| ¿Por qué no usar sa para el analista? | sa administra la instancia; el analista solo necesita consultar reportes. La instalación administrativa y el uso del reporte tienen permisos distintos. |
| ¿WITHOUT LOGIN permite conectarse desde una app? | No. Sirve para probar permisos con EXECUTE AS; una app necesitaría un usuario asociado al mecanismo de autenticación elegido. |
| ¿Cómo sabes que se usa el índice? | Miro el plan de ejecución real y el nombre del índice en sus operadores. Crear un índice no garantiza que el optimizador lo use. |
| ¿Por qué hay huecos en IDENTITY? | Los valores consumidos no se recuperan al hacer ROLLBACK. Una PK debe ser única, no necesariamente consecutiva. |

Practicar cambiando una cantidad y prediciendo el resultado antes de ejecutar. Si una respuesta no está clara, revisar el bloque concreto y comprobarla en la base de prácticas.
