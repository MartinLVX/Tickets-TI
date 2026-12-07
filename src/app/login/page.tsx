import { Suspense } from "react";
import BotonMicrosoft from "./BotonMicrosoft";

export default function LoginPage({ searchParams }: PageProps<"/login">) {
  return (
    <main className="flex flex-1 items-center justify-center bg-slate-100 p-6">
      <div className="w-full max-w-sm rounded-xl bg-white p-8 text-center shadow">
        <h1 className="text-2xl font-semibold text-slate-900">Mesa de ayuda TI</h1>
        <p className="mt-2 mb-8 text-sm text-slate-600">
          Entra con tu cuenta de la empresa para enviar y dar seguimiento a tus solicitudes.
        </p>
        <BotonMicrosoft />
        <Suspense>
          <MensajeError searchParams={searchParams} />
        </Suspense>
      </div>
    </main>
  );
}

async function MensajeError({ searchParams }: Pick<PageProps<"/login">, "searchParams">) {
  const { error } = await searchParams;
  if (!error) return null;
  return (
    <p className="mt-4 text-sm text-red-600">
      No se pudo iniciar sesión. Intenta de nuevo o contacta a TI.
    </p>
  );
}
