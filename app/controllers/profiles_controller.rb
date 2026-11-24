# "Meu perfil": o usuário logado edita os próprios dados. Troca de e-mail e de
# senha ficam fora daqui (e-mail exigirá nova verificação na etapa 2).
class ProfilesController < ApplicationController
  before_action :set_user

  def edit
  end

  def update
    if @user.update(profile_params)
      redirect_to edit_profile_path, notice: "Perfil atualizado.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  private
    def set_user
      # Instância própria: um update inválido não altera o Current.user do cabeçalho.
      @user = User.find(Current.user.id)
    end

    def profile_params
      params.expect(user: %i[ name phone locality_id bio ])
    end
end
