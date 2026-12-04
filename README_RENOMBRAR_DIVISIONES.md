# Renombrar divisiones y subdivisiones — Caja de Herramientas

## Instalación
1. Hacer copia del repositorio y de la base de datos. En el proyecto Supabase de Directorio/Caja (no Connect), ejecutar `sql/INSTALAR_RENOMBRAR_DIVISIONES.sql` completo en SQL Editor. Requiere la instalación V3.3 de subdivisiones y `public.ficoesa_my_role()` ya existentes.
2. Sustituir `herramientas/index.html` en GitHub por el archivo de esta versión. Los demás archivos de aplicación permanecen intactos. Conservar también el nuevo SQL y este README en el repositorio.
3. Recargar la Caja de Herramientas. Entrar como ADMIN y abrir Gestionar recursos > Administrar divisiones y subdivisiones.
4. Pulsar Renombrar junto a una división, tipo de ficha o subdivisión. Escribir un nombre de 2 a 80 caracteres y guardar. Cancelar no modifica nada.
5. Recargar con otro usuario autorizado para comprobar que ve el nombre actualizado, pero no los controles de administración.

## Diseño
- Las siete claves de categoría y las cuatro claves de tipo de ficha son fijas. Solo se editan sus etiquetas, persistidas en `marketing_toolbox_display_names`.
- Las subdivisiones mantienen su UUID, categoría, orden y recursos asociados; Renombrar solo actualiza nombre y fecha. El botón Editar previo se conserva.
- Los nombres se reflejan en navegación, tarjetas, buscador y formularios. Las rutas y reglas especiales de Fichas y Catálogos no cambian.
- Se rechazan duplicados (ignorando mayúsculas/minúsculas) en el mismo nivel/grupo; los nombres se escapan al renderizar.
- Permisos: lectura para admin/worker/boss; actualización solo ADMIN según RLS y permisos de columna. Las subdivisiones conservan su RLS existente, reforzada para UPDATE. Turista no obtiene acceso.
- Si falta la nueva migración, se mantienen los nombres originales y se desactiva el renombrado de divisiones/tipos. La gestión anterior de subdivisiones sigue operativa si su tabla existe.
- La migración puede repetirse sin sobrescribir nombres personalizados existentes.

## Verificación
Pruebas locales de JavaScript con datos simulados: carga de nombres, renombrado de división/tipo/subdivisión, duplicados, conservación de identificadores y control de ADMIN. La prueba completa en navegador no pudo finalizar en este entorno. No se ha probado la integración en Supabase real. Validar ADMIN, WORKER y BOSS en el entorno de pruebas antes de publicar. Para revertir la interfaz, restaurar herramientas/index.html original; la nueva tabla puede permanecer sin afectar a los recursos.
