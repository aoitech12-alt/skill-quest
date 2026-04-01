import { serve } from "https://deno.land/std@0.177.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.38.4'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  // Handle CORS preflight requests
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    )

    const paystackKey = Deno.env.get('PAYSTACK_SECRET_KEY')
    if (!paystackKey) {
      throw new Error("Paystack Secret Key is missing from Environment Variables.")
    }

    const { 
      claimId, 
      userId, 
      rewardType, 
      prizeAmount, 
      bankCode, 
      accountNumber, 
      phoneNumber, 
      networkProvider 
    } = await req.json()

    // 1. Verify Claim exists and is pending
    const { data: claimData, error: claimError } = await supabaseClient
      .from('winner_claims')
      .select('*')
      .eq('id', claimId)
      .eq('user_id', userId)
      .single()

    if (claimError || !claimData) {
      throw new Error('Claim not found or unauthorized')
    }

    if (claimData.status === 'paid') {
      throw new Error('This claim has already been paid')
    }

    let payoutRef = `payout_${Date.now()}_${claimId}`
    let apiResponse;

    // 2. Process Payout with Paystack
    if (rewardType === 'money') {
      // ---- MONEY PAYOUT (Paystack Transfers) ----

      // Step 2A: Create a Transfer Recipient
      const recipientPayload = {
        type: "nuban",
        name: claimData.user_name || "Skill Quest Winner",
        account_number: accountNumber,
        bank_code: bankCode, // NUBAN Bank Code required here by Paystack
        currency: "NGN"
      }

      const recipientRes = await fetch("https://api.paystack.co/transferrecipient", {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${paystackKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(recipientPayload),
      })

      const recipientData = await recipientRes.json()

      if (!recipientData.status) {
        throw new Error(`Paystack Recipient Creation Failed: ${recipientData.message}`)
      }

      const recipientCode = recipientData.data.recipient_code;

      // Step 2B: Initiate the Transfer
      const transferPayload = {
        source: "balance", // transfer from Paystack balance
        amount: Math.round(prizeAmount * 100), // Paystack requires amount in KOBO
        recipient: recipientCode,
        reason: "Skill Quest Winner Payout",
        reference: payoutRef,
      }

      const transferRes = await fetch("https://api.paystack.co/transfer", {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${paystackKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(transferPayload),
      })

      apiResponse = await transferRes.json()

      if (!apiResponse.status) {
        throw new Error(`Paystack Transfer Failed: ${apiResponse.message}`)
      }

    } else if (rewardType === 'data') {
      // ---- DATA PAYOUT (Alternative Provider e.g. Reloadly) ----
      // Note: Paystack does not support Data/Airtime API natively.
      // E.g., Reloadly expects an OAuth token step and then a TopUp call.

      const reloadlyId = Deno.env.get('RELOADLY_CLIENT_ID')
      const reloadlySecret = Deno.env.get('RELOADLY_CLIENT_SECRET')
      
      if (!reloadlyId || !reloadlySecret) {
        throw new Error("Reloadly config missing: Cannot process Data payout. Set RELOADLY_CLIENT_ID and SECRET.")
      }

      // Step 2C: Basic Reloadly auth structure placeholder
      // (Implementation requires correct Reloadly Operator IDs for MTN/Airtel/Glo)
      /* 
      const tokenRes = await fetch("https://auth.reloadly.com/oauth/token", { ... });
      const topUpRes = await fetch("https://topups-sandbox.reloadly.com/topups", { ... });
      */

      // For now, if reaching here, throw placeholder notice
      throw new Error(`Data Provider API integration is active but missing Reloadly setup mapping. Please verify Reloadly Operator IDs in Edge Function.`);

    } else {
      throw new Error('Invalid rewardType. Must be "money" or "data".')
    }

    // 3. Update Database to mark as 'paid'
    const { error: updateError } = await supabaseClient
      .from('winner_claims')
      .update({ 
        status: 'paid', 
        payout_reference: payoutRef,
        paid_at: new Date().toISOString() 
      })
      .eq('id', claimId)

    if (updateError) {
      console.error("Failed to update claim status, but payout succeeded:", updateError)
    }

    return new Response(JSON.stringify({ 
      success: true, 
      message: 'Payout processed successfully',
      data: apiResponse?.data 
    }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } })

  } catch (error) {
    console.error(error.message)
    return new Response(JSON.stringify({ success: false, error: error.message }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 400,
    })
  }
})
