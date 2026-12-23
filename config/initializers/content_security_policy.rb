# La pagina carica solo file di questo sito. L'accesso con Google è un modulo che finisce su accounts.google.com.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.img_src :self, :data
    policy.object_src :none
    policy.base_uri :none
    policy.frame_ancestors :none
    policy.form_action :self, "https://accounts.google.com"
  end
end
