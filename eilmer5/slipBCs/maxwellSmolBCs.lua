-- Maxwell slip velocity + Smoluchowski temperature jump boundary condition (Eilmer5)
-- Assumptions: momentum & thermal accommodation coefficients = 1.0 (fully diffuse).
-- Applies slip/jump to translational (and rotational) temperature only; vibrational is treated separately.

-- Fixed wall temperature (translational) in Kelvin:
local Twall = 297.2

-- Ghost cell state for inviscid fluxes (ensure no penetration and handle slip inviscidly)
function ghostCells(args)
    -- Sample the adjacent interior cell's flow state
    local cell = sampleFluidCell(args.blkId, args.i, args.j, args.k)
    -- Unit normal vector pointing outward of the fluid domain
    local nx, ny, nz = args.csX, args.csY, args.csZ
    -- Compute interior velocity components and normal velocity component
    local ui, vi, wi = cell.vel[1], cell.vel[2], cell.vel[3]
    local Vn = ui*nx + vi*ny + wi*nz  -- normal velocity (scalar)
    -- Reflect normal component to enforce zero normal velocity at wall
    local ghost_u = ui - 2 * Vn * nx
    local ghost_v = vi - 2 * Vn * ny
    local ghost_w = wi - 2 * Vn * nz
    -- For inviscid flow, we leave tangential velocity unchanged (slip allowed in inviscid sense).
    -- Pressure and temperature are taken with zero normal gradients (copy interior values).
    local ghost1 = {
        p       = cell.p,                -- pressure [Pa] (Neumann condition: dp/dn ≈ 0)
        T       = cell.T,                -- translational/rotational temperature [K] (no normal gradient)
        T_modes = cell.T_modes,          -- vibrational temperature (and any other mode) copied from interior
        massf   = cell.massf,            -- species mass fractions (for N₂, just {N2=1.0})
        vel     = {ghost_u, ghost_v, ghost_w}  -- ghost cell velocity vector
    }
    -- Set second ghost cell with same values (maintain gradients zero beyond first ghost)
    local ghost2 = {
        p       = cell.p,
        T       = cell.T,
        T_modes = cell.T_modes,
        massf   = cell.massf,
        vel     = {ghost_u, ghost_v, ghost_w}
    }
    return ghost1, ghost2
end

-- Interface state for viscous fluxes (apply Maxwell slip & Smoluchowski jump)
function interface(args)
    -- Sample interior cell state
    local cell = sampleFluidCell(args.blkId, args.i, args.j, args.k)
    local nx, ny, nz = args.csX, args.csY, args.csZ  -- outward normal unit vector
    local ui, vi, wi = cell.vel[1], cell.vel[2], cell.vel[3]
    -- Compute interior normal velocity and tangential components
    local Vn = ui*nx + vi*ny + wi*nz        -- interior normal velocity
    local u_tan = ui - Vn * nx              -- interior tangential velocity components
    local v_tan = vi - Vn * ny
    local w_tan = wi - Vn * nz
    -- Distance from interior cell center to the wall (projection onto normal)
    local dx = cell.x - args.x
    local dy = cell.y - args.y
    local dz = cell.z - args.z
    local Delta = math.abs(dx*nx + dy*ny + dz*nz)  -- wall-normal distance [m]
    -- Mean free path λ [m] at local conditions (ideal gas assumption for N₂)
    -- Using λ ≈ (μ/p) * sqrt(pi * R * T / 2) for fully diffuse reflection
    local Rgas = 296.8        -- specific gas constant for N₂ [J/(kg·K)]
    local mu = cell.mu        -- dynamic viscosity [Pa·s]
    local p = cell.p          -- pressure [Pa]
    local T_trans = cell.T    -- translational/rotational temperature [K]
    local lambda = mu / p * math.sqrt(math.pi * Rgas * T_trans / 2)
    -- First-order Maxwell slip velocity (σ_m=1): u_slip = (λ/(λ+Δ)) * interior tangential velocity
    local slip_factor = lambda / (lambda + (Delta or 1e-9))
    local u_slip = slip_factor * u_tan
    local v_slip = slip_factor * v_tan
    local w_slip = slip_factor * w_tan
    -- Impose no penetration: normal component at wall = 0
    local vel_interface = { u_slip, v_slip, w_slip }
    -- First-order Smoluchowski temperature jump (σ_t=1) for translational temperature:
    -- T_gas_wall = Twall + [ (2γ/(γ+1)) * Pr * λ / ( (2γ/(γ+1)) * Pr * λ + Δ ) ] * (T_interior - Twall)
    local gamma = 1.40      -- specific heat ratio for N₂ (trans/rot modes)
    local Pr    = 0.72      -- Prandtl number (assume constant)
    local jump_factor = (2*gamma/(gamma+1)) * Pr
    local T_interface = Twall + ( jump_factor * lambda / (jump_factor * lambda + (Delta or 1e-9)) ) * (T_trans - Twall)
    -- Vibrational temperature: assume no jump (wall does not equilibrate vibrationally in this model).
    -- We set vibrational interface temperature equal to the interior cell's vibrational temperature.
    local T_vib_interface = nil
    if cell.T_modes and cell.T_modes[1] then
        T_vib_interface = cell.T_modes[1]  -- keep vibrational temperature unchanged at wall
    end
    -- Return table of interface properties
    return {
        p       = cell.p,                        -- pressure at wall interface [Pa]
        T       = T_interface,                   -- translational (gas) temperature at wall [K]
        T_modes = T_vib_interface and { T_vib_interface } or {},  -- vibrational temperature (no jump applied)
        massf   = cell.massf,                   -- species mass fractions (unchanged)
        vel     = vel_interface                 -- velocity vector at wall (with slip, no normal component)
    }
end

