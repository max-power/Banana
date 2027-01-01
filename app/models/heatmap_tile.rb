require "zlib"

# Renders a heatmap tile as a PNG, coloring each pixel by the number of
# activities that cross it.
class HeatmapTile
  SIZE = ActivityTile::SIZE

  # blobs: ActivityTile#pixels values, palette: a HeatmapPalette
  def initialize(blobs, palette:)
    @blobs   = blobs
    @palette = palette
  end

  def to_png
    png  = "\x89PNG\r\n\x1a\n".b
    png << chunk("IHDR", [ SIZE, SIZE, 8, 6, 0, 0, 0 ].pack("N2C5"))
    png << chunk("IDAT", Zlib::Deflate.deflate(scanlines, Zlib::BEST_SPEED))
    png << chunk("IEND", "")
  end

  private

  def counts
    counts = Array.new(SIZE * SIZE, 0)
    @blobs.each do |blob|
      ActivityTile.unpack_pixels(blob).each do |index|
        counts[index] = [ counts[index] + 1, 255 ].min
      end
    end
    counts
  end

  # Raw RGBA rows, each preceded by a PNG filter byte of 0 (none).
  def scanlines
    stride = SIZE * 4 + 1
    raw    = "\x00".b * (SIZE * stride)

    counts.each_with_index do |count, index|
      next if count.zero?

      y, x   = index.divmod(SIZE)
      offset = y * stride + 1 + x * 4
      @palette[count].each_with_index { |value, channel| raw.setbyte(offset + channel, value) }
    end

    raw
  end

  def chunk(type, data)
    body = type.b + data.b
    [ data.bytesize ].pack("N") + body + [ Zlib.crc32(body) ].pack("N")
  end
end
