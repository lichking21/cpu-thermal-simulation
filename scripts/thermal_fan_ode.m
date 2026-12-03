function rates = thermal_fan_ode(time, state, power, fan_input, p)

T_cpu = state(1);
T_rad = state(2);

% Two states: measured RPM. Three states: RPM is a simulated state.
if numel(state) == 2
    n = fan_input(time);
else
    n = state(3);
end

G_air = p.G0 + p.G_fan * (max(n, 0)/p.n_ref)^p.exponent;
Q_cpu = (T_cpu - T_rad)/p.R_cpu;
Q_air = G_air * (T_rad - p.T_amb);

rates = [(power(time) - Q_cpu)/p.C_cpu; ...
         (Q_cpu - Q_air)/p.C_rad];

if numel(state) == 3
    rates(3) = (fan_input(time) - n)/p.tau_fan;
end

end
