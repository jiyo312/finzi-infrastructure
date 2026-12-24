FROM liquibase/liquibase:5.0

# Add database drivers as needed
RUN lpm add postgresql --global