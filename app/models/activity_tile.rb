require "zlib"

class ActivityTile < ApplicationRecord
  SIZE = 256 # pixels per side

  belongs_to :activity

  # The pixels column lists the pixels an activity crosses, as deflated
  # 16-bit big-endian indices (y * SIZE + x).
  def self.pack_pixels(indices)
    Zlib::Deflate.deflate(indices.pack("S>*"), Zlib::BEST_SPEED)
  end

  def self.unpack_pixels(blob)
    Zlib::Inflate.inflate(blob).unpack("S>*")
  end
end
