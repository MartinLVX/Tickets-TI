import { Suspense } from "react";
import { redirect } from "next/navigation";
import { crearClienteServidor } from "@/lib/supabase/server";

const NOMBRE_ROL = { usuario: "Usuario", tecnico: "Técnico de TI", admin: "Administrador" } as const;

export default function Inicio() {
  return (
    <main className="flex flex-1 flex-col bg-slate-100">
      <header className="flex items-center justify-between bg-white px-6 py-4 shadow-sm">
        <span className="font-semibold text-slate-900">Mesa de ayuda TI</span>
        <form action="/auth/salir" method="post">
          <button className="text-sm text-slate-600 hover:text-slate-900">Cerrar sesión</button>
        </form>
      </header>

      <section className="mx-auto mt-12 w-full max-w-lg rounded-xl bg-white p-8 shadow">
        <Suspense fallback={<div className="h-24 animate-pulse rounded bg-slate-100" />}>
          <Bienvenida />
        </Suspense>
        <p className="mt-6 text-sm text-slate-500">
          El inicio de sesión con Microsoft 365 funciona. Las pantallas de tickets llegan en el paso 3.
        </p>
      </section>
    </main>
  );
}

async function Bienvenida() {
  const supabase = await crearClienteServidor();
  const { data } = await supabase.auth.getClaims();
  if (!data?.claims) redirect("/login");

  const { data: perfil } = await supabase
    .from("perfiles")
    .select("nombre, correo, rol")
    .eq("id", data.claims.sub)
    .single();

  return (
    <>
      <h1 className="text-xl font-semibold text-slate-900">
        Hola, {perfil?.nombre || perfil?.correo}
      </h1>
      <p className="mt-1 text-sm text-slate-600">{perfil?.correo}</p>
      <p className="mt-4 inline-block rounded-full bg-blue-50 px-3 py-1 text-sm text-blue-700">
        {perfil ? NOMBRE_ROL[perfil.rol as keyof typeof NOMBRE_ROL] : "Sin perfil"}
      </p>
    </>
  );
}
