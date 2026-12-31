class TilesController < ApplicationController
  before_action :authenticate!

  def show
    z, x, y = params.values_at(:z, :x, :y).map(&:to_i)

    respond_to do |format|
      format.png do
        scope = ActivityTile.joins(:activity).where(user_id: Current.user.id, z: z, x: x, y: y)
        scope = scope.where(start_year: params[:year].to_i) if params[:year].present?
        scope = scope.where("EXTRACT(MONTH FROM activities.start_time) = ?", params[:month].to_i) if params[:month].present?
        scope = scope.where(activities: { activity_type: params[:type] }) if params[:type].present?

        rows = scope.pluck(:pixels)
        return head :no_content if rows.empty?

        tile = HeatmapTile.new(rows, palette: HeatmapPalette.find(params[:palette]))
        send_data tile.to_png, type: "image/png", disposition: "inline"
      end
    end
  end
end
