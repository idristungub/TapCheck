module ApplicationHelper
  def degrees(celsius) = "#{number_with_precision(celsius, precision: 1, strip_insignificant_zeros: true)}°C"

  def badge(text, colour)
    colours = { red: "bg-red-100 text-red-900", amber: "bg-amber-100 text-amber-900", green: "bg-emerald-100 text-emerald-900" }
    tag.span text, class: "rounded-full px-2.5 py-0.5 text-sm font-medium whitespace-nowrap #{colours.fetch(colour)}"
  end

  def outlet_badge(outlet)
    if outlet.open_problem&.repaired? then badge("Recheck after repair", :amber)
    elsif outlet.open_problem then badge("Needs repair", :red)
    elsif outlet.due? then badge("Check due", :amber)
    else badge("Safe", :green)
    end
  end
end
