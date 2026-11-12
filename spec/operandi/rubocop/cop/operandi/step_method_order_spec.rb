# frozen_string_literal: true

require "rubocop"
require "rubocop/rspec/support"
require "operandi/rubocop"

RSpec.describe RuboCop::Cop::Operandi::StepMethodOrder, :config do
  subject(:cop) { described_class.new(config) }

  let(:config) { RuboCop::Config.new }

  it "reports reversed step methods even with helpers between them" do
    expect_offense(<<~RUBY)
      class MyService < ApplicationService
        step :validate
        step :process

        private

        def process; end
        def helper; end
        def validate; end
            ^^^^^^^^ Operandi/StepMethodOrder: Define step method `validate` before `process` to match the order of `step` declarations.
      end
    RUBY
  end

  it "allows helper and condition methods anywhere between ordered steps" do
    expect_no_offenses(<<~RUBY)
      class MyService < ApplicationService
        step :validate
        step :process, if: :ready?
        step :cleanup, always: true

        def helper; end
        private def validate; end
        def ready?; true; end
        protected def process; end
        def another_helper; end
        private def cleanup; end
      end
    RUBY
  end

  it "reports every method appearing after a later declared step" do
    expect_offense(<<~RUBY)
      class MyService < ApplicationService
        step :validate
        step :process
        step :cleanup

        def cleanup; end
        def validate; end
            ^^^^^^^^ Operandi/StepMethodOrder: Define step method `validate` before `cleanup` to match the order of `step` declarations.
        def process; end
            ^^^^^^^ Operandi/StepMethodOrder: Define step method `process` before `cleanup` to match the order of `step` declarations.
      end
    RUBY
  end

  it "ignores missing and inherited methods when comparing local methods" do
    expect_no_offenses(<<~RUBY)
      class MyService < ApplicationService
        step :inherited, parent: true
        step :validate
        step :missing
        step :process

        def validate; end
        def process; end
      end
    RUBY
  end

  it "still checks local order when another step is missing" do
    expect_offense(<<~RUBY)
      class MyService < ApplicationService
        step :missing
        step :validate
        step :process

        def process; end
        def validate; end
            ^^^^^^^^ Operandi/StepMethodOrder: Define step method `validate` before `process` to match the order of `step` declarations.
      end
    RUBY
  end

  it "uses declaration order even with insertion options and declarations after methods" do
    expect_no_offenses(<<~RUBY)
      class MyService < ApplicationService
        def validate; end
        def prepare; end
        def cleanup; end

        step :validate
        step :prepare, before: :validate
        step :cleanup, after: :validate
      end
    RUBY
  end

  it "recognizes explicit self receivers" do
    expect_offense(<<~RUBY)
      class MyService < ApplicationService
        self.step :validate
        self.step :process

        def process; end
        def validate; end
            ^^^^^^^^ Operandi/StepMethodOrder: Define step method `validate` before `process` to match the order of `step` declarations.
      end
    RUBY
  end

  it "keeps nested classes independent" do
    expect_offense(<<~RUBY)
      class Outer < ApplicationService
        step :validate
        step :process
        def process; end

        class Inner < ApplicationService
          step :process
          step :validate
          def process; end
          def validate; end
        end

        def validate; end
            ^^^^^^^^ Operandi/StepMethodOrder: Define step method `validate` before `process` to match the order of `step` declarations.
      end

    RUBY
  end

  it "keeps sibling classes independent" do
    expect_no_offenses(<<~RUBY)
      class First < ApplicationService
        step :validate
        step :process
        def validate; end
        def process; end
      end
      class Second < ApplicationService
        step :process
        step :validate
        def process; end
        def validate; end
      end
    RUBY
  end

  it "ignores declarations and methods in singleton and module scopes" do
    expect_no_offenses(<<~RUBY)
      class MyService < ApplicationService
        step :validate
        step :process

        def self.process; end
        class << self
          step :process
          def process; end
        end
        module Helpers
          step :process
          def process; end
        end

        def validate; end
        def process; end
      end
    RUBY
  end

  it "ignores declarations and methods inside blocks and methods" do
    expect_no_offenses(<<~RUBY)
      class MyService < ApplicationService
        step :validate
        step :process

        configure do
          step :process
          def process; end
        end
        def helper
          step :process
          def process; end
        end

        def validate; end
        def process; end
      end
    RUBY
  end

  it "ignores non-symbol arguments, other receivers, and classes without steps" do
    expect_no_offenses(<<~RUBY)
      step :outside
      class MyService < ApplicationService
        step
        step dynamic_name
        step "process"
        other.step :process
        step :validate
        def validate; end
        def process; end
      end
      class Empty; end
      class Plain
        def process; end
        def validate; end
      end
    RUBY
  end
end
