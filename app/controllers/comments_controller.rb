class CommentsController < ApplicationController
  load_and_authorize_resource :post
  load_and_authorize_resource through: :post

  def create
    @comment.user = current_user
    if @comment.save
      redirect_to post_path(@post, anchor: "commento-#{@comment.id}"), notice: "Commento pubblicato."
    else
      @comments = Comment.where(post: @post).includes(user: { avatar_attachment: :blob }).order(:id)
      render "posts/show", status: :unprocessable_content
    end
  end

  def destroy
    @comment.destroy!
    redirect_to post_path(@post), notice: "Commento eliminato."
  end

  private
    def comment_params = params.expect(comment: %i[body])
end
