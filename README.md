# CONECTA · Etapa 1

## Estado real
| Parte | Estado |
|---|---|
| Base de datos y permisos | Probada en PostgreSQL 16 local con Supabase simulado. Cargada en el proyecto Supabase "conecta" (incluye almacenamiento de fotos) |
| App Flutter (inicio con categorías) | Escrita, **no compilada todavía** |
| Registro, perfiles, búsqueda, contrataciones, chat, pagos, panel | **No implementados** (etapas 2 a 7) |
| Almacenamiento de fotos y documentos | Configurado en Supabase; pantallas pendientes |

## Estructura
    supabase/migrations/  esquema y catálogos (se ejecutan en Supabase)
    supabase/tests/       pruebas de seguridad (SOLO en una base vacía local o CI)
    lib/core/             tema e identidad
    lib/features/         una carpeta por función
    test/                 pruebas de la app
    assets/logo.svg       logotipo (aún no integrado en la app)

## Pasos
1. **GitHub:** crea un repositorio privado y sube todo el contenido de esta carpeta, incluida `.github` (es oculta).
2. Abre la pestaña **Actions**: debe terminar en verde. Si falla, copia el error y envíamelo.
3. **Supabase:** crea un proyecto. En *SQL Editor* ejecuta `0001_esquema_inicial.sql` y después `0002_datos_base.sql`.
   No ejecutes nada de `supabase/tests/` en Supabase.
4. Con Flutter instalado en un computador:

       flutter create --platforms=web,android --project-name conecta --org cl.conecta .
       (borra test/widget_test.dart si aparece: es un ejemplo de Flutter)
       flutter pub get
       flutter run -d chrome --dart-define=SUPABASE_URL=TU_URL --dart-define=SUPABASE_ANON_KEY=TU_CLAVE_PUBLICA

   Usa solo la clave pública. La clave secreta (`service_role`) no se comparte ni se sube a GitHub.
