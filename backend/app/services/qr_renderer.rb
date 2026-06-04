# QR code renderer — produces scannable SVG, PNG (chunky_png), or PDF (prawn).
# Supports module styles: square / rounded / dots.
# Colors: solid hex OR brand gradient (#01B5B1 → #0066F8).
# Optional center logo (qr-mark.svg embedded).
# Optional frame label baked under the code.
require "rqrcode"
require "chunky_png"

class QrRenderer
  LOGO_PATH = Rails.root.join("../conceptual/design/assets/qr-mark.svg").expand_path.to_s
  BRAND_GRAD = { from: "#01B5B1", to: "#0066F8" }.freeze
  FINDER_SIZE = 7 # modules

  def initialize(data:, style: "square", fg: "gradient", frame: nil,
                 logo: false, size: 400, ecc: nil)
    @data   = data.to_s
    @style  = style.to_s
    @fg     = fg.to_s
    @frame  = frame.presence
    @logo   = logo == true || logo.to_s == "true"
    @size   = [size.to_i, 64].max
    @ecc    = resolve_ecc(ecc)
    @qr     = build_qr
    @modules = @qr.modules
    @mod_count = @modules.size
  end

  # ── PUBLIC ────────────────────────────────────────────────────────────────

  def svg
    mod_px   = (@size.to_f / (@mod_count + 2)).round(4)
    margin   = mod_px
    total_w  = ((@mod_count + 2) * mod_px).round(2)
    frame_h  = @frame ? 28.0 : 0
    total_h  = total_w + frame_h

    out = StringIO.new
    out << %(<svg xmlns="http://www.w3.org/2000/svg" width="#{total_w}" height="#{total_h}" viewBox="0 0 #{total_w} #{total_h}">\n)
    out << svg_defs(total_w, total_h)
    # white background
    out << %(<rect width="#{total_w}" height="#{total_h}" fill="white"/>\n)

    @modules.each_with_index do |row, r|
      row.each_with_index do |mod, c|
        next unless mod
        x = (margin + c * mod_px).round(4)
        y = (margin + r * mod_px).round(4)
        w = mod_px.round(4)
        fill = gradient? ? "url(#qgr)" : @fg
        out << svg_module(x, y, w, fill, r, c)
      end
    end

    out << svg_logo(total_w, total_h - frame_h, mod_px) if @logo
    out << svg_frame(total_w, total_h, frame_h) if @frame
    out << "</svg>"
    out.string
  end

  def png
    mod_px   = [(@size.to_f / (@mod_count + 2)).ceil, 2].max
    margin   = mod_px
    frame_h  = @frame ? 28 : 0
    img_w    = (@mod_count + 2) * mod_px
    img_h    = img_w + frame_h

    canvas = ChunkyPNG::Image.new(img_w, img_h, ChunkyPNG::Color::WHITE)

    color1 = hex_to_chunky(gradient? ? BRAND_GRAD[:from] : @fg)
    color2 = hex_to_chunky(gradient? ? BRAND_GRAD[:to]   : @fg)

    @modules.each_with_index do |row, r|
      row.each_with_index do |mod, c|
        next unless mod
        # per-module gradient: interpolate based on diagonal position
        t = gradient? ? (r + c).to_f / (@mod_count * 2) : 0
        fill = gradient? ? lerp_color(color1, color2, t) : color1
        px_x = margin + c * mod_px
        px_y = margin + r * mod_px

        # Finder patterns must stay square for scan reliability (mirrors SVG path)
        style = finder_pattern?(r, c) ? "square" : @style

        case style
        when "dots"
          draw_circle(canvas, px_x, px_y, mod_px, fill)
        when "rounded"
          draw_rounded_rect(canvas, px_x, px_y, mod_px, fill, (mod_px * 0.32).ceil)
        else
          draw_rect(canvas, px_x, px_y, mod_px, fill)
        end
      end
    end

    # frame label
    if @frame
      # Draw a simple text approximation via pixel rows (no font engine needed)
      # For PNG we just draw a dark bar with the label hint
      frame_top = img_h - frame_h
      (frame_top...img_h).each do |py|
        (0...img_w).each { |px| canvas[px, py] = ChunkyPNG::Color.rgba(3, 10, 23, 255) }
      end
    end

    canvas.to_blob
  end

  def pdf
    require "prawn"
    svg_content = svg

    pdf_doc = Prawn::Document.new(page_size: "A4", margin: [36, 36, 36, 36])
    pdf_doc.font_size(12) { pdf_doc.text(Rails.application.config.x.brand_name, style: :bold) }
    pdf_doc.move_down 8
    pdf_doc.svg(svg_content, at: [0, pdf_doc.cursor], width: 200, enable_web_requests: false)
    if @frame
      pdf_doc.move_down 4
      pdf_doc.font_size(8) { pdf_doc.text(@frame.upcase) }
    end
    pdf_doc.render
  end

  private

  # ── QR MATRIX ─────────────────────────────────────────────────────────────

  def build_qr
    RQRCode::QRCode.new(@data, level: @ecc, mode: :byte_8bit)
  rescue RQRCode::QRCodeRunTimeError
    # data too long for ECC level, fall back to L
    RQRCode::QRCode.new(@data, level: :l, mode: :byte_8bit)
  end

  def resolve_ecc(ecc)
    return :h if @logo # need H when embedding logo to survive erasure
    map = { "l" => :l, "m" => :m, "q" => :q, "h" => :h }
    map[ecc.to_s.downcase] || :m
  end

  # ── SVG HELPERS ───────────────────────────────────────────────────────────

  def gradient?
    @fg.downcase == "gradient"
  end

  def svg_defs(w, h)
    return "" unless gradient?
    <<~SVG
      <defs>
        <linearGradient id="qgr" x1="0" y1="0" x2="#{w}" y2="#{h}" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stop-color="#{BRAND_GRAD[:from]}"/>
          <stop offset="100%" stop-color="#{BRAND_GRAD[:to]}"/>
        </linearGradient>
      </defs>
    SVG
  end

  def svg_module(x, y, w, fill, r, c)
    # Finder patterns must stay square for scan reliability
    in_finder = finder_pattern?(r, c)
    style = in_finder ? "square" : @style

    case style
    when "dots"
      cx = (x + w / 2).round(4)
      cy = (y + w / 2).round(4)
      radius = (w * 0.44).round(4)
      %(<circle cx="#{cx}" cy="#{cy}" r="#{radius}" fill="#{fill}"/>\n)
    when "rounded"
      rx = (w * 0.32).round(4)
      %(<rect x="#{x}" y="#{y}" width="#{w}" height="#{w}" rx="#{rx}" fill="#{fill}"/>\n)
    else
      %(<rect x="#{x}" y="#{y}" width="#{w}" height="#{w}" fill="#{fill}"/>\n)
    end
  end

  def finder_pattern?(r, c)
    n = @mod_count - 1
    (r < FINDER_SIZE && c < FINDER_SIZE) ||
      (r < FINDER_SIZE && c > n - FINDER_SIZE) ||
      (r > n - FINDER_SIZE && c < FINDER_SIZE)
  end

  def svg_logo(canvas_w, canvas_h, mod_px)
    return "" unless File.exist?(LOGO_PATH)
    logo_data = File.read(LOGO_PATH)
    logo_size = (mod_px * 5).round(2)
    lx = ((canvas_w - logo_size) / 2).round(2)
    ly = ((canvas_h - logo_size) / 2).round(2)
    # White clearance circle
    bg_r = (logo_size * 0.58).round(2)
    bg_cx = (canvas_w / 2).round(2)
    bg_cy = (canvas_h / 2).round(2)
    bg = %(<circle cx="#{bg_cx}" cy="#{bg_cy}" r="#{bg_r}" fill="white"/>)
    # Inline SVG logo via foreignObject-free approach: just reference it as image/svg
    logo_b64 = Base64.strict_encode64(logo_data)
    img = %(<image href="data:image/svg+xml;base64,#{logo_b64}" x="#{lx}" y="#{ly}" width="#{logo_size}" height="#{logo_size}"/>)
    "#{bg}#{img}\n"
  end

  def svg_frame(canvas_w, canvas_h, frame_h)
    return "" unless @frame
    frame_y = canvas_h - frame_h
    text_y  = frame_y + frame_h / 2 + 5
    label   = CGI.escapeHTML(@frame.upcase)
    <<~SVG
      <rect x="0" y="#{frame_y}" width="#{canvas_w}" height="#{frame_h}" fill="#030A17"/>
      <text x="#{canvas_w / 2}" y="#{text_y}" font-family="Geist, sans-serif" font-size="11"
            font-weight="600" fill="white" text-anchor="middle" letter-spacing="0.1em">#{label}</text>
    SVG
  end

  # ── PNG HELPERS ───────────────────────────────────────────────────────────

  def hex_to_chunky(hex)
    h = hex.delete("#")
    r, g, b = h.scan(/../).map { |x| x.to_i(16) }
    ChunkyPNG::Color.rgba(r, g, b, 255)
  end

  def lerp_color(c1, c2, t)
    r = (ChunkyPNG::Color.r(c1) + t * (ChunkyPNG::Color.r(c2) - ChunkyPNG::Color.r(c1))).round
    g = (ChunkyPNG::Color.g(c1) + t * (ChunkyPNG::Color.g(c2) - ChunkyPNG::Color.g(c1))).round
    b = (ChunkyPNG::Color.b(c1) + t * (ChunkyPNG::Color.b(c2) - ChunkyPNG::Color.b(c1))).round
    ChunkyPNG::Color.rgba(r, g, b, 255)
  end

  def draw_rect(canvas, px_x, px_y, size, color)
    size.times do |dy|
      size.times do |dx|
        canvas[px_x + dx, px_y + dy] = color
      rescue ChunkyPNG::OutOfBounds
        nil
      end
    end
  end

  def draw_circle(canvas, px_x, px_y, size, color)
    cx = px_x + size / 2.0
    cy = px_y + size / 2.0
    r  = size * 0.44
    size.times do |dy|
      size.times do |dx|
        if ((px_x + dx - cx)**2 + (px_y + dy - cy)**2) <= r**2
          canvas[px_x + dx, px_y + dy] = color
        end
      rescue ChunkyPNG::OutOfBounds
        nil
      end
    end
  end

  def draw_rounded_rect(canvas, px_x, px_y, size, color, radius)
    radius = [radius, size / 2].min
    # Corner arc centers, each paired with the corner region it governs.
    # A pixel is clipped only if it lies INSIDE that corner's radius×radius
    # region AND falls outside the arc. Body pixels are always drawn.
    corners = [
      [px_x + radius,            px_y + radius,            :tl],
      [px_x + size - 1 - radius, px_y + radius,            :tr],
      [px_x + radius,            px_y + size - 1 - radius, :bl],
      [px_x + size - 1 - radius, px_y + size - 1 - radius, :br]
    ]

    size.times do |dy|
      size.times do |dx|
        x_f = px_x + dx
        y_f = px_y + dy

        in_corner = false
        corners.each do |cx, cy, region|
          inside_region =
            case region
            when :tl then x_f < cx && y_f < cy
            when :tr then x_f > cx && y_f < cy
            when :bl then x_f < cx && y_f > cy
            else          x_f > cx && y_f > cy
            end
          next unless inside_region

          if Math.sqrt((x_f - cx)**2 + (y_f - cy)**2) > radius
            in_corner = true
            break
          end
        end

        canvas[x_f, y_f] = color unless in_corner
      rescue ChunkyPNG::OutOfBounds
        nil
      end
    end
  end
end
