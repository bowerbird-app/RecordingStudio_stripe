import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["planFields"]
  static values = { kinds: { type: Object, default: {} } }

  connect() {
    this.refresh()
  }

  refresh() {
    const pack = this.currentKind() === "allowance"
    this.planFieldsTargets.forEach((element) => {
      element.hidden = pack
      element.querySelectorAll("input, select, textarea").forEach((control) => {
        control.disabled = pack
      })
    })
  }

  currentKind() {
    const kind = this.element.querySelector("[name='kind']")
    if (kind) return kind.value || "plan"

    const stripeProduct = this.element.querySelector("[name='stripe_id']")
    if (!stripeProduct || !stripeProduct.value) return "plan"

    return this.kindsValue[stripeProduct.value] || "plan"
  }
}
