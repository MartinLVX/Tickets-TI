import { NextResponse } from "next/server";
import { crearClienteServidor } from "@/lib/supabase/server";

// Microsoft regresa aquí con un código; lo cambiamos por una sesión.
export async function GET(request: Request) {
  const { searchParams, origin } = new URL(request.url);
  const code = searchParams.get("code");

  if (code) {
    const supabase = await crearClienteServidor();
    const { error } = await supabase.auth.exchangeCodeForSession(code);
    if (!error) return NextResponse.redirect(`${origin}/`);
  }

  return NextResponse.redirect(`${origin}/login?error=1`);
}
