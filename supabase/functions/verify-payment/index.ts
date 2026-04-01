import { serve } from "https://deno.land/std@0.177.0/http/server.ts"

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  // Handle CORS
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const paystackSecret = Deno.env.get('PAYSTACK_SECRET_KEY')
    if (!paystackSecret) {
      throw new Error('PAYSTACK_SECRET_KEY is not set')
    }

    const { reference } = await req.json()
    if (!reference) {
      throw new Error('Transaction reference is required')
    }

    // 1. Verify with Paystack API
    const response = await fetch(`https://api.paystack.co/transaction/verify/${reference}`, {
      method: "GET",
      headers: {
        "Authorization": `Bearer ${paystackSecret}`,
        "Content-Type": "application/json",
      },
    })

    const data = await response.json()

    // 2. Return verification status safely back to Flutter App
    if (data.status === true && data.data && data.data.status === 'success') {
      return new Response(JSON.stringify({ verified: true, data: data.data }), {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 200,
      })
    } else {
      return new Response(JSON.stringify({ verified: false, reason: 'Transaction failed or pending' }), {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 200,
      })
    }

  } catch (error) {
    console.error('Verification Error:', error.message)
    return new Response(JSON.stringify({ verified: false, error: error.message }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 400,
    })
  }
})
