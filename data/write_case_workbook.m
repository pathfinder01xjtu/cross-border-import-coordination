function write_case_workbook(file, overview, params, units, sup, ts, hourly, fields, ref)
% Write one case workbook with the sheets in a fixed order.
% Inputs are MATLAB tables, one per sheet. An existing file is replaced so that no old cells remain.
if isfile(file), delete(file); end
writetable(overview, file, 'Sheet', 'Overview');
writetable(params,   file, 'Sheet', 'Parameters');
writetable(units,    file, 'Sheet', 'SG_units');
writetable(sup,      file, 'Sheet', 'Suppliers');
writetable(ts,       file, 'Sheet', 'Halfhourly');
writetable(hourly,   file, 'Sheet', 'Hourly_weather');
writetable(fields,   file, 'Sheet', 'Field_notes');
writetable(ref,      file, 'Sheet', 'Parameter_map');
end
