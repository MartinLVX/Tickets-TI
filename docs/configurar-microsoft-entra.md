# Registrar la app en Microsoft Entra ID (≈10 min)

Esto permite que tus usuarios entren con su cuenta de Microsoft 365. Solo lo hace un administrador, una vez.

1. Entra a **https://entra.microsoft.com** con tu cuenta de administrador.
2. Menú izquierdo: **Entra ID → App registrations → New registration**.
3. Llena:
   - **Name:** `Mesa de ayuda TI`
   - **Supported account types:** *Accounts in this organizational directory only (Single tenant)*
   - **Redirect URI:** tipo **Web**, valor `http://127.0.0.1:54321/auth/v1/callback`
4. Clic en **Register**.
5. En la página **Overview** copia:
   - **Application (client) ID** → será `AZURE_CLIENT_ID`
   - **Directory (tenant) ID** → va en `AZURE_TENANT_URL`
6. Menú **Certificates & secrets → Client secrets → New client secret**. Descripción `local`, vigencia 24 meses → **Add**.
   Copia la columna **Value** (no el *Secret ID*); solo se muestra una vez. → será `AZURE_CLIENT_SECRET`
7. Menú **API permissions**: debe aparecer *Microsoft Graph → User.Read*. Clic en **Add a permission → Microsoft Graph → Delegated** y marca `email`, `openid`, `profile`, `offline_access` → **Add permissions** → **Grant admin consent**.

## Poner los datos en el proyecto
En la carpeta del proyecto, copia `supabase/.env.example` como `supabase/.env` y llénalo:

```
AZURE_CLIENT_ID=<Application (client) ID>
AZURE_CLIENT_SECRET=<Value del secreto>
AZURE_TENANT_URL=https://login.microsoftonline.com/<Directory (tenant) ID>
```

`supabase/.env` no se sube a GitHub (está en `.gitignore`).

> Cuando la app pase a tu servidor, agregarás otra Redirect URI con la dirección del servidor (paso 4).
