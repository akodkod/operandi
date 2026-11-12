# frozen_string_literal: true

module RuboCop
  module Cop
    module Operandi
      # Orders locally defined step methods by the source order of their declarations.
      # Other methods may appear anywhere between step methods. Missing or inherited
      # methods are ignored, and before:/after: options do not change source order.
      #
      # @example
      #   # bad
      #   class MyService < ApplicationService
      #     step :validate
      #     step :process
      #
      #     def process; end
      #     def validate; end
      #   end
      #
      #   # good
      #   class MyService < ApplicationService
      #     step :validate
      #     step :process
      #
      #     def validate; end
      #     def helper; end
      #     def process; end
      #   end
      class StepMethodOrder < Base
        MSG = "Define step method `%<name>s` before `%<previous>s` to match the order of `step` declarations."

        SCOPES = [:class, :module, :sclass, :def, :defs, :block, :numblock].freeze

        def on_class(node)
          declarations = local_nodes(node, :send).select { |call| step_call?(call) }
          order = declarations.map { |call| call.first_argument.value }.uniq
          methods = local_nodes(node, :def).select { |method| order.include?(method.method_name) }

          check_order(methods, order)
        end

        private

        def local_nodes(node, type)
          node.each_descendant(type).select do |child|
            child.each_ancestor(*SCOPES).first.equal?(node)
          end
        end

        def step_call?(node)
          node.method_name == :step &&
            (node.receiver.nil? || node.receiver.self_type?) &&
            node.first_argument&.sym_type?
        end

        def check_order(methods, order)
          highest = -1
          methods.each do |method|
            index = order.index(method.method_name)
            if index < highest
              add_offense(method.loc.name, message: format(MSG, name: method.method_name, previous: order[highest]))
            else
              highest = index
            end
          end
        end
      end
    end
  end
end
