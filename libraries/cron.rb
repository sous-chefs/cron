# frozen_string_literal: true

module Cron
  module Cookbook
    module CronHelpers
      module_function

      def validate_numeric(spec, min, max)
        return false if spec.to_s.empty?

        spec.to_s.split(',', -1).all? do |entry|
          parts = %r{\A(\*|\d+)(?:-(\d+))?(?:/(\d+))?\z}.match(entry)
          next false unless parts

          first, last, step = parts.captures
          next false if step && (step.to_i.zero? || (first != '*' && !last))
          next last.nil? if first == '*'

          first.to_i.between?(min, max) && (!last || last.to_i.between?(first.to_i, max))
        end
      end

      def expand_names(spec, names, offset)
        return spec unless spec.is_a?(String)

        spec.gsub(%r{(?<![[:alnum:]/])[a-z]{3}(?![[:alnum:]])}i) do |word|
          index = names.index(word.downcase)
          index ? (index + offset).to_s : word
        end
      end

      def month_numbers(spec)
        expand_names(spec, %w(jan feb mar apr may jun jul aug sep oct nov dec), 1)
      end

      def weekday_numbers(spec)
        expand_names(spec, %w(sun mon tue wed thu fri sat), 0)
      end

      def validate_month(spec)
        validate_numeric(month_numbers(spec), 1, 12)
      end

      def validate_dow(spec)
        validate_numeric(weekday_numbers(spec), 0, 7)
      end
    end
  end
end
