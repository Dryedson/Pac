// Edge Function: proxy para geração de avatar via Pollinations.ai
// Resolve o problema de CORS no Flutter Web — o servidor baixa a imagem
// e retorna como base64 no JSON (sem restrições de CORS).
//
// Deploy: supabase functions deploy generate-avatar --no-verify-jwt

import { serve } from "https://deno.land/std@0.168.0/http/server.ts"

// Headers CORS para permitir chamadas do Flutter Web
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  // Responde preflight CORS
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const { prompt, width = 512, height = 512, seed = 42 } = await req.json()

    if (!prompt) {
      return new Response(
        JSON.stringify({ error: 'prompt é obrigatório' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      )
    }

    // Monta a URL do Pollinations.ai com o prompt
    const encodedPrompt = encodeURIComponent(prompt)
    const pollinationsUrl =
      `https://image.pollinations.ai/prompt/${encodedPrompt}` +
      `?width=${width}&height=${height}&nologo=true&nofeed=true&seed=${seed}`

    console.log(`[generate-avatar] Buscando imagem do Pollinations...`)
    console.log(`[generate-avatar] URL: ${pollinationsUrl.substring(0, 120)}...`)

    // Baixa a imagem do Pollinations (server-side, sem CORS)
    const response = await fetch(pollinationsUrl)

    if (!response.ok) {
      console.error(`[generate-avatar] Pollinations retornou ${response.status}`)
      return new Response(
        JSON.stringify({ error: `Pollinations retornou HTTP ${response.status}` }),
        { status: 502, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      )
    }

    // Converte a imagem para base64 para retornar no JSON
    const imageBuffer = await response.arrayBuffer()
    const uint8Array = new Uint8Array(imageBuffer)

    // Conversão segura para base64 (suporta imagens grandes)
    let binary = ''
    const chunkSize = 8192
    for (let i = 0; i < uint8Array.length; i += chunkSize) {
      const chunk = uint8Array.subarray(i, Math.min(i + chunkSize, uint8Array.length))
      binary += String.fromCharCode(...chunk)
    }
    const base64Data = btoa(binary)

    const contentType = response.headers.get('content-type') || 'image/jpeg'

    console.log(`[generate-avatar] ✅ Imagem gerada: ${uint8Array.length} bytes (${contentType})`)

    return new Response(
      JSON.stringify({
        data: base64Data,
        mimeType: contentType,
        size: uint8Array.length,
      }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    )
  } catch (error) {
    console.error(`[generate-avatar] Erro: ${error.message}`)
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    )
  }
})
