# Correr la app en tu equipo

Requisitos: haber seguido [instalar-en-windows.md](instalar-en-windows.md) y [configurar-microsoft-entra.md](configurar-microsoft-entra.md). Docker Desktop debe estar abierto.

## La primera vez
En PowerShell:

```powershell
cd $HOME\Documents
git clone https://github.com/MartinLVX/tickets-ti.git
cd tickets-ti
npm install
npx supabase start
```

`supabase start` tarda varios minutos la primera vez (descarga Supabase). Al terminar imprime varias líneas; copia el valor **Publishable key** (empieza con `sb_publishable_`).

Crea el archivo `.env.local` (copia de `.env.example`) y pega esa clave:

```
NEXT_PUBLIC_SUPABASE_URL=http://127.0.0.1:54321
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
```

## Cada vez que quieras usarla

```powershell
npx supabase start
npm run dev
```

Abre **http://localhost:3000** y entra con tu cuenta de Microsoft.

## Volverte administrador
Todos entran como *usuario*. Para darte el rol de admin la primera vez, abre **http://127.0.0.1:54323** (Supabase Studio) → **SQL Editor** y ejecuta:

```sql
update perfiles set rol = 'admin' where correo = 'tu-correo@empresa.com';
```

Haz lo mismo con `rol = 'tecnico'` para los otros 2 técnicos (después de que hayan entrado una vez). Más adelante esto se podrá hacer desde la pantalla de Administración.

## Apagar
```powershell
npx supabase stop
```
Los datos se conservan entre reinicios.
