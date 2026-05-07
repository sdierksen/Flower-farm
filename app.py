import streamlit as st
import pandas as pd

# Page configuration
st.set_page_config(page_title="Bouquet Price Calculator", page_icon="💐")

@st.cache_data
def load_data():
    # Loading the uploaded dataset
    df = pd.read_csv('total_price_per_stem.csv')
    # Standardize names for easier searching
    df['flower_name'] = df['flower_name'].str.strip().str.title()
    # Handle any missing prices by filling with 0 or dropping
    df = df.dropna(subset=['charged_price_per_stem'])
    return df

def main():
    st.title("💐 Bouquet Price Calculator")
    st.markdown("Select your flowers and quantities below to calculate the total price.")

    df = load_data()
    
    # Initialize a "shopping cart" in the session state to remember choices
    if 'cart' not in st.session_state:
        st.session_state.cart = []

    # --- INPUT SECTION ---
    with st.container():
        col1, col2 = st.columns([2, 1])
        
        with col1:
            # Dropdown menu for flower names
            flower_options = sorted(df['flower_name'].unique())
            selected_flower = st.selectbox("Choose a flower:", flower_options)
            
        with col2:
            # Quantity input
            quantity = st.number_input("Quantity:", min_value=1, value=1, step=1)

        if st.button("Add to Bouquet", use_container_width=True):
            # Get the price for the selected flower
            price = df[df['flower_name'] == selected_flower]['charged_price_per_stem'].values[0]
            st.session_state.cart.append({
                "Flower": selected_flower,
                "Qty": quantity,
                "Price per Stem": price,
                "Subtotal": price * quantity
            })
            st.success(f"Added {quantity}x {selected_flower}!")

    # --- SUMMARY SECTION ---
    if st.session_state.cart:
        st.divider()
        st.subheader("Your Bouquet Summary")
        
        cart_df = pd.DataFrame(st.session_state.cart)
        
        # Display the table
        st.table(cart_df.style.format({
            "Price per Stem": "${:.2f}",
            "Subtotal": "${:.2f}"
        }))
        
        # Calculate Total
        total_price = cart_df['Subtotal'].sum()
        
        st.metric(label="Total Bouquet Price", value=f"${total_price:.2f}")

        # Clear button
        if st.button("Start New Bouquet"):
            st.session_state.cart = []
            st.rerun()
    else:
        st.info("Your bouquet is currently empty. Add some flowers above!")

if __name__ == "__main__":
    main()