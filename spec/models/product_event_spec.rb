require "rails_helper"

RSpec.describe ProductEvent do
  subject(:product_event) { build(:product_event) }

  it { is_expected.to belong_to(:collection).optional }

  it do
    is_expected.to define_enum_for(:event_type)
      .with_values(view: "view", click: "click", add_to_cart: "add_to_cart")
      .backed_by_column_of_type(:string)
      .validating
  end

  it ".occurred_between includes the start and excludes the end" do
    window_start = Time.zone.parse("2026-12-01 00:00")
    inside = create(:product_event, occurred_at: window_start)
    create(:product_event, occurred_at: window_start + 1.day)

    expect(described_class.occurred_between(window_start, window_start + 1.day)).to contain_exactly(inside)
  end

  it "rejects an unknown event_type at the database level" do
    product_event.save!

    expect { product_event.update_column(:event_type, "purchase") }.to raise_error(ActiveRecord::CheckViolation)
  end
end
