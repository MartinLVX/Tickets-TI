# Preparar tu equipo Windows (≈30 min)

Instala estas cuatro herramientas. Todas son gratuitas.

1. **Git** – https://git-scm.com/download/win (deja las opciones por defecto).
2. **Node.js 22 LTS** – https://nodejs.org (botón "LTS").
3. **Docker Desktop** – https://www.docker.com/products/docker-desktop/
   - Durante la instalación deja marcada la opción **"Use WSL 2"**.
   - Si Windows pide instalar o actualizar WSL, acepta y reinicia.
   - Ábrelo una vez y espera a que diga *Engine running*.
4. **Visual Studio Code** (opcional, para ver el código) – https://code.visualstudio.com

## Comprobar
Abre **PowerShell** y ejecuta:

```powershell
git --version
node --version
docker --version
npx supabase --version
```

Si los cuatro responden con un número de versión, ya está listo.
