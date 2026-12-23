import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["fields", "clearDays", "clearAmount"]

  connect() {
    this.sync()
  }

  sync() {
    const offered = this.element.querySelector("input[name='trial_offered']")
    const on = Boolean(offered?.checked)

    this.fieldsTarget.hidden = !on
    this.fieldsTarget.querySelectorAll("input").forEach((input) => {
      input.disabled = !on
    })
    this.clearDaysTarget.disabled = on
    this.clearAmountTarget.disabled = on
  }
}
