import { Controller } from "@hotwired/stimulus"

// Counts down while the tap runs, and says straight away whether a temperature is safe.
// The server makes the real decision when the reading is saved.
export default class extends Controller {
  static targets = ["timer", "input", "message"]
  static values = { hot: Boolean, limit: Number, seconds: Number }

  disconnect() {
    clearInterval(this.interval)
  }

  start() {
    clearInterval(this.interval)
    // Uses the clock, because phones slow timers down when the screen is off.
    const endsAt = Date.now() + this.secondsValue * 1000
    const tick = () => {
      const left = Math.ceil((endsAt - Date.now()) / 1000)
      if (left > 0) {
        this.timerTarget.textContent = `${Math.floor(left / 60)}:${String(left % 60).padStart(2, "0")}`
      } else {
        clearInterval(this.interval)
        this.interval = null
        this.timerTarget.textContent = "Measure now"
        this.inputTarget.focus()
      }
    }
    this.interval = setInterval(tick, 250)
    tick()
  }

  judge() {
    const celsius = this.inputTarget.valueAsNumber
    if (Number.isNaN(celsius)) return this.say("", "")

    const isSafe = this.hotValue ? celsius >= this.limitValue : celsius < this.limitValue
    if (isSafe) this.say("Safe.", "text-emerald-800")
    else if (this.hotValue) this.say(`Too cool. Hot water should be at least ${this.limitValue}°C. Saving will report a problem.`, "text-red-800")
    else this.say(`Too warm. Cold water should be below ${this.limitValue}°C. Saving will report a problem.`, "text-red-800")
  }

  say(text, colour) {
    this.messageTarget.textContent = text
    this.messageTarget.className = `w-full text-sm ${colour}`
  }
}
