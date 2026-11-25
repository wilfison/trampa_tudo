# Domínio

Os models do app e as regras que vivem neles.

* [Localização (Municipality e Locality)](localizacao.md) - Município e suas localidades (sede e comunidades); usuário e vaga apontam só para a localidade.
* [Usuário (User)](usuario.md) - Conta única que publica vagas e se candidata; guarda celular em E.164, verificação de e-mail, papel de admin e suspensão.
* [Vaga (JobPosting)](vaga.md) - Vaga publicada por um usuário numa localidade, com tipo de contratação e modalidade; listada na home e editável só pelo dono.
* [Candidatura (JobApplication)](candidatura.md) - Candidatura em um clique de um usuário a uma vaga de outro, sem mensagem nem currículo; o candidato pode retirá-la.
