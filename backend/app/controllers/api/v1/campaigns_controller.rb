module Api
  module V1
    class CampaignsController < ApplicationController
      before_action :set_campaign, only: [:show, :update, :destroy]

      def index
        campaigns = current_user.campaigns.order(created_at: :desc)
        render json: { data: campaigns.map { |c| serialize(c) } }
      end

      def create
        campaign = current_user.campaigns.build(campaign_params)
        if campaign.save
          render json: { data: serialize(campaign) }, status: :created
        else
          render_error(campaign.errors.full_messages)
        end
      end

      def show
        render json: { data: serialize(@campaign) }
      end

      def update
        if @campaign.update(campaign_params)
          render json: { data: serialize(@campaign) }
        else
          render_error(@campaign.errors.full_messages)
        end
      end

      def destroy
        @campaign.destroy
        head :no_content
      end

      private

      def set_campaign
        @campaign = current_user.campaigns.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render_error(["Campaign not found"], status: :not_found)
      end

      def campaign_params
        params.require(:campaign).permit(:name, :color)
      end

      def serialize(campaign)
        flatten_resource(CampaignSerializer, campaign)
      end
    end
  end
end
