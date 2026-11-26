# Domínio

Os models do app e as regras que vivem neles.

* [Localização (Municipality e Locality)](localizacao.md) - Município e suas localidades (sede e comunidades); usuário e vaga apontam só para a localidade.
* [Usuário (User)](usuario.md) - Conta única que publica vagas e se candidata; guarda celular em E.164, verificação de e-mail, papel de admin e suspensão.
* [Vaga (JobPosting)](vaga.md) - Vaga publicada por um usuário numa localidade, com tipo de contratação e modalidade; listada na home e editável só pelo dono.
* [Categoria (Category)](categoria.md) - Seção de vagas como as de um fórum; toda vaga tem uma, a home agrupa as vagas abertas por ela e cada uma tem página própria em /categorias/:slug.
* [Denúncia (Report)](denuncia.md) - Denúncia de vaga feita por um usuário com e-mail confirmado, revisada pelo admin na fila /admin/denuncias.
* [Candidatura (JobApplication)](candidatura.md) - Candidatura em um clique de um usuário a uma vaga de outro, sem mensagem nem currículo; o candidato pode retirá-la.
