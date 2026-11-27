# Programa IQ · Tabla quirúrgica Oftalmología HGGB

App web para armar la tabla quirúrgica diaria (Monoblock / CAA) buscando por RUT, compartida en tiempo real entre computadores con Supabase.

## Puesta en marcha (una sola vez)

1. **Supabase** (cuenta eric.delafuente.c@gmail.com): crear un proyecto → SQL Editor → pegar `supabase_programa_iq.sql` → Run.
2. **Usuarios**: Authentication → Users → *Add user* → correo + contraseña, marcar *Auto Confirm User*. Uno por persona.
3. **Cerrar registro público**: Authentication → Sign In / Providers → desactivar *Allow new users to sign up*.
4. **Datos de conexión**: Project Settings → API → copiar *Project URL* y la clave *publishable* (o *anon*).
5. **GitHub Pages**: este repositorio → Settings → Pages → Branch `main` / root → Save.
6. Abrir el link, pegar URL y clave (solo la primera vez), entrar con el usuario.

## Qué queda dónde
- **Tablas programadas** → Supabase (compartidas, con registro de quién hizo cada cambio).
- **Bases de producción y tablas anteriores** → solo en cada computador (se cargan una vez por PC).
- Copia local de las tablas en el navegador por si se corta internet; los cambios se suben solos al volver.
