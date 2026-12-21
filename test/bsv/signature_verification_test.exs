defmodule BSV.SignatureVerificationTest do
  @moduledoc "Invalid signatures must never verify. Guards the patched curvy in vendor/."
  use ExUnit.Case, async: true

  alias BSV.{KeyPair, Message, OutPoint, PubKey, Script, Tx, TxIn, TxOut, VM}

  # r = s = 0, DER and compact, and bytes that don't parse.
  @zero_der <<0x30, 6, 2, 1, 0, 2, 1, 0>>
  @invalid [@zero_der, <<27, 0::512>>, <<31, 0::512>>, "not a signature"]

  test "Message.verify refuses invalid signatures" do
    pubkey = KeyPair.new().pubkey

    for signature <- @invalid do
      refute Message.verify(Base.encode64(signature), "challenge", pubkey) == true
    end
  end

  test "OP_CHECKSIG pushes false for invalid signatures" do
    tx = %Tx{
      inputs: [
        %TxIn{
          outpoint: %OutPoint{hash: <<0::256>>, vout: 0},
          sequence: 0xFFFFFFFF,
          script: %Script{}
        }
      ],
      outputs: []
    }

    txout = %TxOut{satoshis: 1000, script: %Script{}}
    pubkey = PubKey.to_binary(KeyPair.new().pubkey)

    for signature <- [@zero_der, "not a signature"] do
      vm = %VM{ctx: {tx, 0, txout}, stack: [pubkey, signature <> <<0x41>>]}
      assert VM.op_checksig(vm).stack == [<<>>]
    end
  end
end
