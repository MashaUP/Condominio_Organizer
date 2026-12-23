# Non finiscono mai nei registri: password, token, codici d'invito, testi e indirizzi delle persone.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :cvv, :cvc,
  :codice, :flat_code, :code, :state, :testo, :body, :message, :latitudine, :longitudine
]
